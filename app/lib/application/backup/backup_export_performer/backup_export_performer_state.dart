part of 'backup_export_performer_cubit.dart';

@freezed
sealed class BackupExportPerformerState with _$BackupExportPerformerState {
  const factory BackupExportPerformerState.initial() = _Initial;

  /// Making the file (stretching the password takes a moment) or waiting
  /// for the share sheet or save dialog.
  const factory BackupExportPerformerState.inProgress() = _InProgress;

  /// The backup was shared or saved.
  const factory BackupExportPerformerState.done({
    required BackupDestination destination,
  }) = _Done;

  const factory BackupExportPerformerState.failure() = _Failure;
}
