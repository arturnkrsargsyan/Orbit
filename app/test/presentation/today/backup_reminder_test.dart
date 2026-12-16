import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:orbit_core/orbit_core.dart';
import 'package:orbit_core/testing.dart';

import '../../helpers/fake_backup_files.dart';
import '../../helpers/pump_orbit_app.dart';

void main() {
  const offset = Duration(hours: 4);
  final now = DateTime.utc(2026, 12, 16, 9);
  FakeClock clock() => FakeClock(nowUtc: now, utcOffset: offset);

  Future<FakeMoodRepository> oneMood() async {
    final moods = FakeMoodRepository();
    await moods.create(
      MoodInput(
        moment: LocalMoment.fromLocal(DateTime(2026, 12, 16, 10), offset),
        score: Score(6),
      ),
    );
    return moods;
  }

  testWidgets('reminds after 30 days of use with no backup', (tester) async {
    final testClock = clock();
    final backup = FakeBackupRepository(
      firstUsedAt: now.subtract(const Duration(days: 31)),
      clock: testClock,
    );
    await pumpOrbitApp(
      tester,
      clock: testClock,
      moods: await oneMood(),
      backup: backup,
      backupFiles: FakeBackupFiles(),
      size: const Size(320, 640),
    );
    expect(find.text('Make your first backup'), findsOneWidget);
    expect(tester.takeException(), isNull);

    await tester.ensureVisible(find.text('Back up'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Back up'));
    await tester.pumpAndSettle();
    expect(find.text('Protect with password'), findsOneWidget);
  });

  testWidgets('says how old the last one is; Not now hides it', (tester) async {
    final testClock = clock();
    final backup = FakeBackupRepository(
      firstUsedAt: now.subtract(const Duration(days: 200)),
      lastExport: now.subtract(const Duration(days: 45)),
      clock: testClock,
    );
    await pumpOrbitApp(
      tester,
      clock: testClock,
      moods: await oneMood(),
      backup: backup,
    );
    expect(find.text('Time for a backup'), findsOneWidget);
    expect(
      find.textContaining('Your last backup was 1 month ago'),
      findsOneWidget,
    );

    await tester.tap(find.text('Not now'));
    await tester.pumpAndSettle();
    expect(find.text('Time for a backup'), findsNothing);
    expect(backup.snoozedAt, now);
  });

  testWidgets('no reminder with nothing logged yet', (tester) async {
    final testClock = clock();
    await pumpOrbitApp(
      tester,
      clock: testClock,
      backup: FakeBackupRepository(
        firstUsedAt: now.subtract(const Duration(days: 60)),
        clock: testClock,
      ),
    );
    expect(find.text('Make your first backup'), findsNothing);
  });
}
