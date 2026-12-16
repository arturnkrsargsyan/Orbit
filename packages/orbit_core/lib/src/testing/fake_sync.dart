import 'dart:async';

import 'package:fpdart/fpdart.dart';
import 'package:orbit_core/src/domain/backup/backup.dart';
import 'package:orbit_core/src/domain/core/failure.dart';
import 'package:orbit_core/src/domain/core/result.dart';
import 'package:orbit_core/src/domain/sync/i_sync_client.dart';
import 'package:orbit_core/src/domain/sync/i_sync_host.dart';
import 'package:orbit_core/src/domain/sync/i_sync_repository.dart';
import 'package:orbit_core/src/domain/sync/paired_device.dart';
import 'package:orbit_core/src/domain/sync/pairing_code.dart';
import 'package:orbit_core/src/domain/sync/sync_message.dart';

/// Paired devices in memory. The message exchange isn't faked: core tests
/// cover it with real databases.
class FakeSyncRepository implements ISyncRepository {
  FakeSyncRepository({List<PairedDevice> paired = const []})
    : _paired = [...paired];

  final List<PairedDevice> _paired;
  final _changes = StreamController<void>.broadcast();

  List<PairedDevice> get paired => List.unmodifiable(_paired);

  /// Adds or replaces [device], as pairing and syncing do.
  void put(PairedDevice device) {
    _paired
      ..removeWhere((d) => d.deviceId == device.deviceId)
      ..add(device);
    _changes.add(null);
  }

  @override
  Stream<Result<List<PairedDevice>>> watchPaired() async* {
    yield Right(paired);
    await for (final _ in _changes.stream) {
      yield Right(paired);
    }
  }

  @override
  FutureResult<void> forget(String deviceId) async {
    _paired.removeWhere((d) => d.deviceId == deviceId);
    _changes.add(null);
    return const Right(null);
  }

  @override
  FutureResult<SyncHello> hello({
    required String peerId,
    required String deviceName,
  }) => throw UnimplementedError();

  @override
  FutureResult<List<SyncMessage>> changesFor(SyncHello peer) =>
      throw UnimplementedError();

  @override
  FutureResult<({MergeSummary summary, SyncAck ack})> receive(
    SyncHello peer,
    List<SyncMessage> messages,
  ) => throw UnimplementedError();

  @override
  FutureResult<void> acknowledged(SyncHello peer, SyncAck ack) =>
      throw UnimplementedError();
}

/// A PC side that hands out codes and lets a test say a phone paired.
class FakeSyncHost implements ISyncHost {
  FakeSyncHost({this.repository});

  /// Where a paired phone shows up, when given.
  final FakeSyncRepository? repository;

  final _events = StreamController<SyncHostEvent>.broadcast();
  int _codes = 0;

  @override
  bool isListening = false;

  @override
  int? get port => isListening ? 47820 : null;

  /// The code last handed out; null once closed.
  PairingCode? openCode;

  @override
  Stream<SyncHostEvent> get events => _events.stream;

  @override
  FutureResult<void> start({required String deviceName}) async {
    isListening = true;
    return const Right(null);
  }

  @override
  Future<void> stop() async => isListening = false;

  @override
  FutureResult<PairingCode> openPairing({required String deviceName}) async {
    isListening = true;
    final code = PairingCode(
      deviceId: 'pc',
      deviceName: deviceName,
      addresses: const ['192.168.1.20'],
      port: 47820,
      fingerprint: 'ab',
      secret: 'secret-${++_codes}',
    );
    openCode = code;
    return Right(code);
  }

  @override
  void closePairing() => openCode = null;

  /// As if [name] scanned the code: pairs it and says so.
  void phonePairs(String name) {
    repository?.put(PairedDevice(deviceId: 'phone-$name', name: name));
    _events.add(PhonePaired(name));
  }

  /// Sends [event] as if it happened.
  void emit(SyncHostEvent event) => _events.add(event);
}

/// A phone side whose answers a test sets.
class FakeSyncClient implements ISyncClient {
  FakeSyncClient({this.repository, DateTime Function()? now})
    : _now = now ?? DateTime.now;

  final FakeSyncRepository? repository;
  final DateTime Function() _now;

  /// When set, the next pair or sync fails with it (and clears it).
  Failure? failNext;

  /// What a sync reports as received.
  MergeSummary received = const MergeSummary(
    added: 0,
    updated: 0,
    alreadyHad: 0,
  );

  final List<PairingCode> pairedWith = [];
  int syncs = 0;
  List<SyncAddress> lastFound = const [];

  Failure? _takeFailure() {
    final failure = failNext;
    failNext = null;
    return failure;
  }

  @override
  FutureResult<PairedDevice> pair(
    PairingCode code, {
    required String deviceName,
  }) async {
    if (_takeFailure() case final failure?) return Left(failure);
    pairedWith.add(code);
    final device = PairedDevice(deviceId: code.deviceId, name: code.deviceName);
    repository?.put(device);
    return Right(device);
  }

  @override
  FutureResult<SyncResult> sync({
    required String deviceName,
    List<SyncAddress> found = const [],
  }) async {
    if (_takeFailure() case final failure?) return Left(failure);
    syncs++;
    lastFound = found;
    final pc = repository?.paired.firstOrNull;
    if (pc != null) {
      repository!.put(
        PairedDevice(deviceId: pc.deviceId, name: pc.name, lastSyncAt: _now()),
      );
    }
    return Right(SyncResult(peerName: pc?.name ?? 'PC', received: received));
  }
}
