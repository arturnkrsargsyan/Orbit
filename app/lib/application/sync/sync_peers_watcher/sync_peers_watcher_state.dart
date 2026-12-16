part of 'sync_peers_watcher_cubit.dart';

@freezed
abstract class SyncPeersWatcherState with _$SyncPeersWatcherState {
  const factory SyncPeersWatcherState({
    required SyncRole role,

    /// False until the first list arrives.
    @Default(false) bool isLoaded,
    @Default(<PairedDevice>[]) List<PairedDevice> devices,
  }) = _SyncPeersWatcherState;
}
