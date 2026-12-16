import 'dart:developer';
import 'dart:ui';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:injectable/injectable.dart';
import 'package:orbit/application/backup/backup_files.dart';
import 'package:orbit_core/orbit_core.dart';

part 'backup_export_performer_cubit.freezed.dart';
part 'backup_export_performer_state.dart';

/// Where an exported backup goes (vault: D038).
enum BackupDestination { share, save }

/// Makes a backup and hands it to the share sheet or a save dialog. Closing
/// either without finishing goes back to the start, quietly.
@injectable
class BackupExportPerformerCubit extends Cubit<BackupExportPerformerState> {
  BackupExportPerformerCubit(this._backup, this._files, this._clock)
    : super(const BackupExportPerformerState.initial());

  final IBackupRepository _backup;
  final BackupFiles _files;
  final Clock _clock;

  /// Encrypted when [password] is given. [origin] anchors the share sheet
  /// on iPad.
  Future<void> export({
    required BackupDestination to,
    String? password,
    Rect? origin,
  }) async {
    if (state is _InProgress) return;
    emit(const BackupExportPerformerState.inProgress());

    final made = await _backup.export(password: password);
    if (isClosed) return;
    final bytes = made.match((failure) {
      log('Backup export: ${failure.message}');
      return null;
    }, (bytes) => bytes);
    if (bytes == null) {
      emit(const BackupExportPerformerState.failure());
      return;
    }

    final name = BackupFile.nameFor(LocalMoment.now(_clock).date);
    final bool went;
    try {
      went = switch (to) {
        BackupDestination.share => await _files.share(
          bytes,
          name,
          origin: origin,
        ),
        BackupDestination.save => await _files.save(bytes, name),
      };
    } on Object catch (error) {
      log('Backup ${to.name}: $error');
      if (!isClosed) emit(const BackupExportPerformerState.failure());
      return;
    }
    if (isClosed) return;
    if (!went) {
      emit(const BackupExportPerformerState.initial());
      return;
    }
    // Only a backup that left the app counts as the last backup.
    await _backup.recordExport();
    if (!isClosed) emit(BackupExportPerformerState.done(destination: to));
  }
}
