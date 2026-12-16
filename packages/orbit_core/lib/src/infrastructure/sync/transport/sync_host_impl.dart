import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:drift/drift.dart';
import 'package:injectable/injectable.dart';
import 'package:orbit_core/src/domain/core/clock.dart';
import 'package:orbit_core/src/domain/core/failure.dart';
import 'package:orbit_core/src/domain/core/result.dart';
import 'package:orbit_core/src/domain/sync/device_identity.dart';
import 'package:orbit_core/src/domain/sync/i_sync_host.dart';
import 'package:orbit_core/src/domain/sync/i_sync_repository.dart';
import 'package:orbit_core/src/domain/sync/paired_device.dart';
import 'package:orbit_core/src/domain/sync/pairing_code.dart';
import 'package:orbit_core/src/infrastructure/core/guard.dart';
import 'package:orbit_core/src/infrastructure/database/orbit_database.dart';
import 'package:orbit_core/src/infrastructure/sync/transport/sync_handshake.dart';
import 'package:orbit_core/src/infrastructure/sync/transport/sync_identity.dart';
import 'package:orbit_core/src/infrastructure/sync/transport/sync_session.dart';
import 'package:orbit_core/src/infrastructure/sync/transport/sync_wire.dart';

@LazySingleton(as: ISyncHost)
class SyncHostImpl implements ISyncHost {
  SyncHostImpl(
    this._db,
    this._sync,
    this._identities,
    this._clock,
    this._device, {
    @ignoreParam InternetAddress? bindAddress,
    @ignoreParam this._preferredPort = defaultPort,
  }) : _bindAddress = bindAddress ?? InternetAddress.anyIPv4;

  final OrbitDatabase _db;
  final ISyncRepository _sync;
  final SyncIdentityStore _identities;
  final Clock _clock;
  final DeviceIdentity _device;
  final InternetAddress _bindAddress;
  final int _preferredPort;

  /// Orbit's usual port, so the phone's last address keeps working across
  /// PC restarts. If something else has it, any free port; the phone then
  /// finds the PC by discovery.
  static const int defaultPort = 47820;

  /// A phone has this long to say who it is after connecting.
  static const Duration _greetingTimeout = Duration(seconds: 10);

  HttpServer? _server;
  _OpenCode? _code;
  String _deviceName = '';
  final _events = StreamController<SyncHostEvent>.broadcast();

  @override
  bool get isListening => _server != null;

  /// The port listened on, once listening.
  int? get port => _server?.port;

  @override
  Stream<SyncHostEvent> get events => _events.stream;

  @override
  FutureResult<void> start({required String deviceName}) =>
      guard('start listening for phones', () async {
        _deviceName = deviceName;
        if (_server != null) return;
        final identity = await _identities.loadOrCreate();
        final context = SecurityContext()
          ..useCertificateChainBytes(utf8.encode(identity.certificatePem))
          ..usePrivateKeyBytes(utf8.encode(identity.keyPem));
        HttpServer server;
        try {
          server = await HttpServer.bindSecure(
            _bindAddress,
            _preferredPort,
            context,
          );
        } on SocketException {
          server = await HttpServer.bindSecure(_bindAddress, 0, context);
        }
        _server = server;
        server.listen((request) => unawaited(_onRequest(request)));
      });

  @override
  Future<void> stop() async {
    closePairing();
    await _server?.close(force: true);
    _server = null;
  }

  @override
  FutureResult<PairingCode> openPairing({required String deviceName}) =>
      guard('make a pairing code', () async {
        final started = await start(deviceName: deviceName);
        started.getOrElse((failure) => throw FailureException(failure));
        final code = _OpenCode(
          SyncHashes.randomSecret(),
          _clock.nowUtc().add(pairingLifetime),
        );
        _code = code;
        return PairingCode(
          deviceId: _device.id,
          deviceName: deviceName,
          addresses: await _addresses(),
          port: _server!.port,
          fingerprint: (await _identities.loadOrCreate()).fingerprint,
          secret: code.secret,
        );
      });

  @override
  void closePairing() => _code = null;

  Future<List<String>> _addresses() async {
    if (_bindAddress.isLoopback) return [_bindAddress.address];
    final interfaces = await NetworkInterface.list(
      type: InternetAddressType.IPv4,
    );
    return [
      for (final interface in interfaces)
        for (final address in interface.addresses) address.address,
    ];
  }

  Future<void> _onRequest(HttpRequest request) async {
    if (request.uri.path != SyncHandshake.path ||
        !WebSocketTransformer.isUpgradeRequest(request)) {
      request.response.statusCode = HttpStatus.notFound;
      await request.response.close();
      return;
    }
    final wire = SyncWire(await WebSocketTransformer.upgrade(request));
    try {
      final greeting = await wire.next().timeout(_greetingTimeout);
      switch (greeting['type']) {
        case SyncHandshake.pair:
          await _pair(wire, greeting);
        case SyncHandshake.auth:
          await _syncWith(wire, greeting);
      }
    } on Object {
      // A stranger, a dropped phone or a refusal: the phone has its own
      // account of it; nothing is half-saved here.
    } finally {
      await wire.close();
    }
  }

  Future<void> _pair(SyncWire wire, Map<String, Object?> greeting) async {
    final code = _code;
    final phoneId = greeting['deviceId'];
    final phoneName = greeting['deviceName'];
    if (code == null ||
        greeting['secret'] != code.secret ||
        _clock.nowUtc().isAfter(code.expiresAt) ||
        phoneId is! String ||
        phoneName is! String) {
      wire.send(SyncHandshake.denied(SyncConnectionProblem.codeExpired));
      return;
    }
    // One use only.
    _code = null;
    final token = SyncHashes.randomSecret();
    await _db
        .into(_db.syncPeers)
        .insertOnConflictUpdate(
          SyncPeersCompanion.insert(
            deviceId: phoneId,
            name: Value(phoneName),
            tokenHash: Value(SyncHashes.ofText(token)),
          ),
        );
    wire.send(
      SyncHandshake.paired(
        deviceId: _device.id,
        deviceName: _deviceName,
        token: token,
      ),
    );
    _events.add(PhonePaired(phoneName));
  }

  Future<void> _syncWith(SyncWire wire, Map<String, Object?> greeting) async {
    final phoneId = greeting['deviceId'];
    final token = greeting['token'];
    final phone = phoneId is String
        ? await (_db.select(
            _db.syncPeers,
          )..where((p) => p.deviceId.equals(phoneId))).getSingleOrNull()
        : null;
    if (phone == null ||
        phone.tokenHash == null ||
        token is! String ||
        SyncHashes.ofText(token) != phone.tokenHash) {
      wire.send(SyncHandshake.denied(SyncConnectionProblem.forgotten));
      return;
    }
    final name = phone.name ?? 'Phone';
    wire
      ..peerName = name
      ..send(
        SyncHandshake.welcome(deviceId: _device.id, deviceName: _deviceName),
      );
    try {
      final summary = await runSyncSession(
        wire,
        _sync,
        peerId: phone.deviceId,
        deviceName: _deviceName,
      );
      _events.add(
        PhoneSynced(name, SyncResult(peerName: name, received: summary)),
      );
    } on FailureException catch (error) {
      _events.add(PhoneSyncFailed(name, error.failure));
    }
  }
}

final class _OpenCode {
  const _OpenCode(this.secret, this.expiresAt);

  final String secret;
  final DateTime expiresAt;
}
