import 'package:flutter_test/flutter_test.dart';
import 'package:orbit/application/backup/backup_export_performer/backup_export_performer_cubit.dart';
import 'package:orbit_core/orbit_core.dart';
import 'package:orbit_core/testing.dart';

import '../../helpers/fake_backup_files.dart';

void main() {
  late FakeClock clock;
  late FakeBackupRepository backup;
  late FakeBackupFiles files;
  late BackupExportPerformerCubit cubit;

  setUp(() {
    clock = FakeClock(nowUtc: DateTime.utc(2026, 12, 16, 9));
    backup = FakeBackupRepository(clock: clock);
    files = FakeBackupFiles();
    cubit = BackupExportPerformerCubit(backup, files, clock);
  });
  tearDown(() => cubit.close());

  test('shares a protected backup named for today and notes it', () async {
    await cubit.export(to: BackupDestination.share, password: 'secret');
    expect(backup.exports, ['secret']);
    expect(files.shared, ['orbit-2026-12-16.orbit']);
    expect(backup.lastExport, clock.nowUtc());
    expect(
      cubit.state,
      const BackupExportPerformerState.done(
        destination: BackupDestination.share,
      ),
    );
  });

  test('saves without a password', () async {
    await cubit.export(to: BackupDestination.save);
    expect(backup.exports, [null]);
    expect(files.saved, hasLength(1));
  });

  test('closing the share sheet goes back quietly, not noted', () async {
    files.completes = false;
    await cubit.export(to: BackupDestination.share, password: 'secret');
    expect(cubit.state, const BackupExportPerformerState.initial());
    expect(backup.lastExport, isNull);
  });

  test('fails when the backup can’t be made', () async {
    backup.failExport = const UnexpectedFailure('disk');
    await cubit.export(to: BackupDestination.save);
    expect(cubit.state, const BackupExportPerformerState.failure());
    expect(files.saved, isEmpty);
  });

  test('fails when the share sheet throws', () async {
    files.throwNext = Exception('no sheet');
    await cubit.export(to: BackupDestination.share);
    expect(cubit.state, const BackupExportPerformerState.failure());
    expect(backup.lastExport, isNull);
  });
}
