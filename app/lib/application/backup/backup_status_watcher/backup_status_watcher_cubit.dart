import 'dart:async';
import 'dart:developer';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:injectable/injectable.dart';
import 'package:orbit_core/orbit_core.dart';

part 'backup_status_watcher_cubit.freezed.dart';
part 'backup_status_watcher_state.dart';

/// When the last backup was, and whether to remind about one: Settings
/// shows the first, Today the second (vault: D038).
@injectable
class BackupStatusWatcherCubit extends Cubit<BackupStatusWatcherState> {
  BackupStatusWatcherCubit(this._backup, this._clock)
    : super(const BackupStatusWatcherState());

  final IBackupRepository _backup;
  final Clock _clock;
  StreamSubscription<Result<BackupStatus>>? _subscription;

  void start() {
    unawaited(_subscription?.cancel());
    _subscription = _backup.watchStatus().listen(
      (result) => result.match(
        // Without a status there's just no line and no reminder.
        (failure) => log('Backup status: ${failure.message}'),
        (status) => emit(
          BackupStatusWatcherState(
            isLoaded: true,
            lastExport: status.lastExport,
            isReminderDue: status.isDue(_clock.nowUtc()),
          ),
        ),
      ),
    );
  }

  /// "Not now" on the reminder.
  Future<void> snooze() async {
    // Hidden at once; the saved snooze keeps it hidden.
    emit(state.copyWith(isReminderDue: false));
    final result = await _backup.snoozeReminder();
    result.match((failure) => log('Backup snooze: ${failure.message}'), (_) {});
  }

  @override
  Future<void> close() async {
    await _subscription?.cancel();
    return super.close();
  }
}
