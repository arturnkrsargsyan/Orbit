part of 'backup_import_performer_cubit.dart';

/// Why a backup couldn't be brought in.
enum BackupImportProblem {
  /// Not an Orbit backup, or damaged beyond opening.
  notABackup,

  /// Opened, but its records don't fit together; nothing was merged.
  damaged,

  /// Made by a newer Orbit: updating the app opens it.
  fromNewerApp,

  /// Something else went wrong (reading the file, the database).
  unexpected,
}

/// Steps of bringing a backup in: pick → password if protected → preview →
/// merge → summary (vault: D038).
@freezed
sealed class BackupImportPerformerState with _$BackupImportPerformerState {
  const factory BackupImportPerformerState.initial() = _Initial;

  /// Reading the picked file.
  const factory BackupImportPerformerState.opening() = _Opening;

  /// Closed the picker without picking: nothing to do.
  const factory BackupImportPerformerState.cancelled() = _Cancelled;

  /// The backup is protected. [wrongPassword] after a try that failed;
  /// [checking] while a password is being tried.
  const factory BackupImportPerformerState.needsPassword({
    @Default(false) bool wrongPassword,
    @Default(false) bool checking,
  }) = _NeedsPassword;

  /// Opened: what it holds, before anything changes.
  const factory BackupImportPerformerState.preview({
    required BackupPreview preview,
  }) = _Preview;

  const factory BackupImportPerformerState.merging() = _Merging;

  const factory BackupImportPerformerState.merged({
    required MergeSummary summary,
  }) = _Merged;

  const factory BackupImportPerformerState.failure({
    required BackupImportProblem problem,
  }) = _Failure;
}
