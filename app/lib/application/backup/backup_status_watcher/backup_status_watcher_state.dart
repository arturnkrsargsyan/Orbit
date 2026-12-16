part of 'backup_status_watcher_cubit.dart';

@freezed
abstract class BackupStatusWatcherState with _$BackupStatusWatcherState {
  const factory BackupStatusWatcherState({
    /// False until the first status arrives.
    @Default(false) bool isLoaded,

    /// When a backup last left the app (UTC); null if never.
    DateTime? lastExport,

    /// Whether Today should remind about a backup (vault: D038).
    @Default(false) bool isReminderDue,
  }) = _BackupStatusWatcherState;
}
