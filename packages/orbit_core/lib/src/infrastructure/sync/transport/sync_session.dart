import 'package:orbit_core/src/domain/backup/backup.dart';
import 'package:orbit_core/src/domain/core/failure.dart';
import 'package:orbit_core/src/domain/core/result.dart';
import 'package:orbit_core/src/domain/sync/i_sync_repository.dart';
import 'package:orbit_core/src/domain/sync/sync_message.dart';
import 'package:orbit_core/src/infrastructure/core/guard.dart';
import 'package:orbit_core/src/infrastructure/sync/transport/sync_wire.dart';

/// One two-way sync over a [SyncWire], the same on both sides (vault:
/// D040): hellos, changes both ways at once, merge, acks.
///
/// When a side refuses (versions, clocks), the other reaches the same
/// answer from the same two hellos, so each just stops.
Future<MergeSummary> runSyncSession(
  SyncWire wire,
  ISyncRepository sync, {
  required String peerId,
  required String deviceName,
}) async {
  wire.sendMessage(
    _value(await sync.hello(peerId: peerId, deviceName: deviceName)),
  );
  final hello = await wire.nextMessage();
  if (hello is! SyncHello || hello.deviceId != peerId) {
    throw FailureException(
      SyncConnectionFailure(
        SyncConnectionProblem.wrongDevice,
        peerName: wire.peerName,
      ),
    );
  }
  _value(await sync.changesFor(hello)).forEach(wire.sendMessage);

  final received = <SyncMessage>[];
  while (received.lastOrNull is! SyncDone) {
    received.add(await wire.nextMessage());
  }
  final saved = _value(await sync.receive(hello, received));
  wire.sendMessage(saved.ack);

  // Our changes are saved there only once its ack arrives; without it the
  // next sync simply sends them again.
  if (await wire.nextMessage() case final SyncAck ack) {
    _value(await sync.acknowledged(hello, ack));
  }
  return saved.summary;
}

T _value<T>(Result<T> result) =>
    result.getOrElse((failure) => throw FailureException(failure));
