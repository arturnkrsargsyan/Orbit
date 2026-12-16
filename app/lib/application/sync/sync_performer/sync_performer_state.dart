part of 'sync_performer_cubit.dart';

@freezed
sealed class SyncPerformerState with _$SyncPerformerState {
  const factory SyncPerformerState.idle() = _Idle;
  const factory SyncPerformerState.pairing() = _Pairing;

  /// Paired with the PC called [pcName]; a sync follows.
  const factory SyncPerformerState.paired(String pcName) = _Paired;
  const factory SyncPerformerState.syncing() = _Syncing;
  const factory SyncPerformerState.synced(SyncResult result) = _Synced;
  const factory SyncPerformerState.forgotten(String name) = _Forgotten;

  /// [message] is ready to show.
  const factory SyncPerformerState.failure(String message) = _Failure;
}
