import 'package:flutter_test/flutter_test.dart';
import 'package:orbit/application/backup/backup_status_watcher/backup_status_watcher_cubit.dart';
import 'package:orbit_core/testing.dart';

void main() {
  final now = DateTime.utc(2026, 12, 16, 9);

  Future<BackupStatusWatcherCubit> started(FakeBackupRepository backup) async {
    final cubit = BackupStatusWatcherCubit(backup, FakeClock(nowUtc: now))
      ..start();
    addTearDown(cubit.close);
    await Future<void>.delayed(Duration.zero);
    return cubit;
  }

  test('a new install has no backup and no reminder yet', () async {
    final cubit = await started(FakeBackupRepository(firstUsedAt: now));
    expect(cubit.state.isLoaded, isTrue);
    expect(cubit.state.lastExport, isNull);
    expect(cubit.state.isReminderDue, isFalse);
  });

  test('after 30 days without one it reminds; Not now hides it', () async {
    final backup = FakeBackupRepository(
      firstUsedAt: now.subtract(const Duration(days: 30)),
      clock: FakeClock(nowUtc: now),
    );
    final cubit = await started(backup);
    expect(cubit.state.isReminderDue, isTrue);

    await cubit.snooze();
    await Future<void>.delayed(Duration.zero);
    expect(cubit.state.isReminderDue, isFalse);
    expect(backup.snoozedAt, now);
  });

  test('a backup ends the reminder', () async {
    final backup = FakeBackupRepository(
      firstUsedAt: now.subtract(const Duration(days: 40)),
      clock: FakeClock(nowUtc: now),
    );
    final cubit = await started(backup);
    expect(cubit.state.isReminderDue, isTrue);

    await backup.recordExport();
    await Future<void>.delayed(Duration.zero);
    expect(cubit.state.isReminderDue, isFalse);
    expect(cubit.state.lastExport, now);
  });
}
