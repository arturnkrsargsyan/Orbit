import 'package:orbit_core/src/domain/backup/backup.dart';
import 'package:orbit_core/src/domain/core/result.dart';
import 'package:orbit_core/src/domain/sync/paired_device.dart';
import 'package:orbit_core/src/domain/sync/sync_message.dart';

/// Two-way sync with a paired device, without the connection (vault: Sync,
/// D040). Both sides: [hello], swap hellos, [changesFor] the other, swap
/// changes, [receive] them, swap acks, [acknowledged].
abstract interface class ISyncRepository {
  /// This device's hello to [peerId], saying how far its changes are
  /// already here.
  FutureResult<SyncHello> hello({
    required String peerId,
    required String deviceName,
  });

  /// What [peer] doesn't have yet: batches of [SyncChanges], then a
  /// [SyncDone]. Fails with `SyncRefusedFailure` when the two can't sync.
  FutureResult<List<SyncMessage>> changesFor(SyncHello peer);

  /// Merges what [peer] sent, all or nothing, and notes how far it's been
  /// heard from. [messages] must end with its [SyncDone]; a sync cut short
  /// saves nothing (`SyncDataFailure`). Returns what changed here and the
  /// [SyncAck] to send back.
  FutureResult<({MergeSummary summary, SyncAck ack})> receive(
    SyncHello peer,
    List<SyncMessage> messages,
  );

  /// [peer] confirmed it saved this device's changes.
  FutureResult<void> acknowledged(SyncHello peer, SyncAck ack);

  /// The devices this one is paired with (vault: D041).
  Stream<Result<List<PairedDevice>>> watchPaired();

  /// Unpairs [deviceId]: it can't sync here until paired again.
  FutureResult<void> forget(String deviceId);
}
