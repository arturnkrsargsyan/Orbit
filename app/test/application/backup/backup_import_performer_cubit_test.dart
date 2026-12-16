import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:orbit/application/backup/backup_import_performer/backup_import_performer_cubit.dart';
import 'package:orbit_core/orbit_core.dart';
import 'package:orbit_core/testing.dart';

import '../../helpers/fake_backup_files.dart';

void main() {
  late FakeBackupRepository backup;
  late FakeBackupFiles files;
  late BackupImportPerformerCubit cubit;

  setUp(() {
    backup = FakeBackupRepository();
    files = FakeBackupFiles(picked: Uint8List.fromList([1, 2, 3]));
    cubit = BackupImportPerformerCubit(backup, files);
  });
  tearDown(() => cubit.close());

  test('pick → preview → merge → summary', () async {
    await cubit.pick();
    expect(
      cubit.state,
      isA<BackupImportPerformerState>().having(
        (s) => s.whenOrNull(preview: (p) => p.counts.moods),
        'moods in preview',
        1200,
      ),
    );
    await cubit.merge();
    expect(
      cubit.state,
      BackupImportPerformerState.merged(summary: backup.summary),
    );
    expect(backup.merges, 1);
  });

  test('cancelling the picker cancels', () async {
    files.picked = null;
    await cubit.pick();
    expect(cubit.state, const BackupImportPerformerState.cancelled());
  });

  test('a protected backup asks for its password until it’s right', () async {
    backup.password = 'secret';
    await cubit.pick();
    expect(cubit.state, const BackupImportPerformerState.needsPassword());

    await cubit.unlock('nope');
    expect(
      cubit.state,
      const BackupImportPerformerState.needsPassword(wrongPassword: true),
    );

    await cubit.unlock('secret');
    expect(cubit.state.whenOrNull(preview: (p) => p.protected), isTrue);
  });

  test('not a backup, newer app and damaged are told apart', () async {
    backup.failOpen = const InvalidBackupFailure('junk');
    await cubit.pick();
    expect(
      cubit.state,
      const BackupImportPerformerState.failure(
        problem: BackupImportProblem.notABackup,
      ),
    );

    backup.failOpen = const InvalidBackupFailure('new', fromNewerApp: true);
    await cubit.pick();
    expect(
      cubit.state,
      const BackupImportPerformerState.failure(
        problem: BackupImportProblem.fromNewerApp,
      ),
    );

    await cubit.pick();
    backup.failMerge = const InvalidBackupFailure('broken');
    await cubit.merge();
    expect(
      cubit.state,
      const BackupImportPerformerState.failure(
        problem: BackupImportProblem.damaged,
      ),
    );
  });

  test('merge does nothing before a preview', () async {
    await cubit.merge();
    expect(cubit.state, const BackupImportPerformerState.initial());
    expect(backup.merges, 0);
  });
}
