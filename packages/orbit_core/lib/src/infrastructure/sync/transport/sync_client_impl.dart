import 'dart:async';
import 'dart:io';

import 'package:drift/drift.dart';
import 'package:injectable/injectable.dart';
import 'package:orbit_core/src/domain/core/failure.dart';
import 'package:orbit_core/src/domain/core/result.dart';
import 'package:orbit_core/src/domain/sync/device_identity.dart';
import 'package:orbit_core/src/domain/sync/i_sync_client.dart';
import 'package:orbit_core/src/domain/sync/i_sync_repository.dart';
import 'package:orbit_core/src/domain/sync/paired_device.dart';
import 'package:orbit_core/src/domain/sync/pairing_code.dart';
import 'package:orbit_core/src/infrastructure/core/guard.dart';
import 'package:orbit_core/src/infrastructure/database/orbit_database.dart';
import 'package:orbit_core/src/infrastructure/sync/transport/sync_handshake.dart';
import 'package:orbit_core/src/infrastructure/sync/transport/sync_identity.dart';
import 'package:orbit_core/src/infrastructure/sync/transport/sync_session.dart';
import 'package:orbit_core/src/infrastructure/sync/transport/sync_wire.dart';

@LazySingleton(as: ISyncClient)
class SyncClientImpl implements ISyncClient {
  SyncClientImpl(this._db, this._sync, this._device);

  final OrbitDatabase _db;
  final ISyncRepository _sync;
  final DeviceIdentity _device;

  /// Per address: on the same Wi-Fi a PC answers well within this.
  static const Duration connectTimeout = Duration(seconds: 4);

  @override
  FutureResult<PairedDevice> pair(
    PairingCode code, {
    required String deviceName,
  }) => guard('pair with the PC', () async {
    final (wire, address) = await _connect(
      [for (final host in code.addresses) SyncAddress(host, code.port)],
      fingerprint: code.fingerprint,
      peerName: code.deviceName,
    );
    try {
      wire.send(
        SyncHandshake.pairing(
          deviceId: _device.id,
          deviceName: deviceName,
          secret: code.secret,
        ),
      );
      final pc = await _answer(wire);
      final token = pc.token;
      if (pc.deviceId != code.deviceId || token == null) {
        throw _failure(SyncConnectionProblem.wrongDevice, code.deviceName);
      }
      // One PC per phone (vault: D041): pairing again replaces it.
      await _db.transaction(() async {
        await (_db.delete(
          _db.syncPeers,
        )..where((p) => p.fingerprint.isNotNull())).go();
        await _db
            .into(_db.syncPeers)
            .insertOnConflictUpdate(
              SyncPeersCompanion.insert(
                deviceId: pc.deviceId,
                name: Value(pc.deviceName),
                fingerprint: Value(code.fingerprint),
                token: Value(token),
                address: Value('$address'),
              ),
            );
      });
      return PairedDevice(deviceId: pc.deviceId, name: pc.deviceName);
    } finally {
      await wire.close();
    }
  });

  @override
  FutureResult<SyncResult> sync({
    required String deviceName,
    List<SyncAddress> found = const [],
  }) => guard('sync with the PC', () async {
    final pc = await (_db.select(
      _db.syncPeers,
    )..where((p) => p.fingerprint.isNotNull())).getSingleOrNull();
    final fingerprint = pc?.fingerprint;
    final token = pc?.token;
    if (pc == null || fingerprint == null || token == null) {
      throw _failure(SyncConnectionProblem.notPaired, null);
    }
    final name = pc.name ?? 'your PC';
    final last = _parse(pc.address);
    final (wire, address) = await _connect(
      [?last, ...found.where((a) => a != last)],
      fingerprint: fingerprint,
      peerName: name,
    );
    try {
      wire.send(
        SyncHandshake.authenticating(deviceId: _device.id, token: token),
      );
      final answer = await _answer(wire);
      if (answer.deviceId != pc.deviceId) {
        throw _failure(SyncConnectionProblem.wrongDevice, name);
      }
      final summary = await runSyncSession(
        wire,
        _sync,
        peerId: pc.deviceId,
        deviceName: deviceName,
      );
      await (_db.update(_db.syncPeers)
            ..where((p) => p.deviceId.equals(pc.deviceId)))
          .write(SyncPeersCompanion(address: Value('$address')));
      return SyncResult(peerName: answer.deviceName, received: summary);
    } finally {
      await wire.close();
    }
  });

  /// The first of [addresses] that answers with the pinned certificate.
  Future<(SyncWire, SyncAddress)> _connect(
    List<SyncAddress> addresses, {
    required String fingerprint,
    required String peerName,
  }) async {
    var someoneElse = false;
    for (final address in addresses) {
      // No trusted roots: every certificate goes through the check below,
      // which accepts only the paired PC's.
      final client = HttpClient(
        context: SecurityContext(withTrustedRoots: false),
      )..connectionTimeout = connectTimeout;
      client.badCertificateCallback = (certificate, _, _) {
        final matches = SyncHashes.fingerprint(certificate.der) == fingerprint;
        if (!matches) someoneElse = true;
        return matches;
      };
      try {
        // Closed through the SyncWire it's handed to.
        // ignore: close_sinks
        final socket = await WebSocket.connect(
          'wss://$address${SyncHandshake.path}',
          customClient: client,
        ).timeout(connectTimeout);
        return (SyncWire(socket, peerName: peerName), address);
      } on Object {
        // Try the next address.
      }
    }
    throw _failure(
      someoneElse
          ? SyncConnectionProblem.wrongDevice
          : SyncConnectionProblem.unreachable,
      peerName,
    );
  }

  Future<({String deviceId, String deviceName, String? token})> _answer(
    SyncWire wire,
  ) async {
    final json = await wire.next();
    return SyncHandshake.accepted(json) ??
        (throw _failure(SyncHandshake.deniedWith(json), wire.peerName));
  }

  static SyncAddress? _parse(String? address) {
    final at = address?.lastIndexOf(':') ?? -1;
    if (address == null || at < 0) return null;
    final port = int.tryParse(address.substring(at + 1));
    return port == null ? null : SyncAddress(address.substring(0, at), port);
  }

  static FailureException _failure(
    SyncConnectionProblem problem,
    String? peerName,
  ) => FailureException(SyncConnectionFailure(problem, peerName: peerName));
}
