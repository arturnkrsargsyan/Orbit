import 'dart:developer';
import 'dart:typed_data';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:injectable/injectable.dart';
import 'package:orbit/application/backup/backup_files.dart';
import 'package:orbit_core/orbit_core.dart';

part 'backup_import_performer_cubit.freezed.dart';
part 'backup_import_performer_state.dart';

/// Brings a backup in: picks the file, opens it (asking for the password if
/// it's protected), shows what it holds, then merges it (vault: D007, D038).
@injectable
class BackupImportPerformerCubit extends Cubit<BackupImportPerformerState> {
  BackupImportPerformerCubit(this._backup, this._files)
    : super(const BackupImportPerformerState.initial());

  final IBackupRepository _backup;
  final BackupFiles _files;

  Uint8List? _bytes;
  BackupContents? _contents;

  /// Lets the person pick a file, then opens it.
  Future<void> pick() async {
    if (state is! _Initial && state is! _Failure) return;
    emit(const BackupImportPerformerState.opening());
    final Uint8List? bytes;
    try {
      bytes = await _files.pick();
    } on Object catch (error) {
      log('Backup pick: $error');
      if (!isClosed) {
        emit(
          const BackupImportPerformerState.failure(
            problem: BackupImportProblem.unexpected,
          ),
        );
      }
      return;
    }
    if (isClosed) return;
    if (bytes == null) {
      emit(const BackupImportPerformerState.cancelled());
      return;
    }
    _bytes = bytes;
    await _open();
  }

  /// Tries [password] on the protected backup.
  Future<void> unlock(String password) async {
    final current = state;
    if (current is! _NeedsPassword || current.checking) return;
    emit(current.copyWith(checking: true));
    await _open(password: password);
  }

  /// Merges the opened backup in.
  Future<void> merge() async {
    final contents = _contents;
    if (contents == null || state is! _Preview) return;
    emit(const BackupImportPerformerState.merging());
    final result = await _backup.merge(contents);
    if (isClosed) return;
    result.match((failure) {
      log('Backup merge: ${failure.message}');
      _fail(
        failure is InvalidBackupFailure
            ? BackupImportProblem.damaged
            : BackupImportProblem.unexpected,
      );
    }, (summary) => emit(BackupImportPerformerState.merged(summary: summary)));
  }

  Future<void> _open({String? password}) async {
    final bytes = _bytes;
    if (bytes == null) return;
    final result = await _backup.open(bytes, password: password);
    if (isClosed) return;
    result.match(
      (failure) => switch (failure) {
        PasswordNeededFailure() => emit(
          const BackupImportPerformerState.needsPassword(),
        ),
        WrongPasswordFailure() => emit(
          const BackupImportPerformerState.needsPassword(wrongPassword: true),
        ),
        InvalidBackupFailure(:final fromNewerApp) => _fail(
          fromNewerApp
              ? BackupImportProblem.fromNewerApp
              : BackupImportProblem.notABackup,
        ),
        _ => _fail(BackupImportProblem.unexpected, reason: failure.message),
      },
      (contents) {
        _contents = contents;
        emit(BackupImportPerformerState.preview(preview: contents.preview));
      },
    );
  }

  void _fail(BackupImportProblem problem, {String? reason}) {
    if (reason != null) log('Backup open: $reason');
    _bytes = null;
    _contents = null;
    emit(BackupImportPerformerState.failure(problem: problem));
  }
}
