import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:orbit_core/orbit_core.dart';
import 'package:orbit_core/testing.dart';

import '../../helpers/fake_backup_files.dart';
import '../../helpers/pump_orbit_app.dart';

void main() {
  Future<void> openSettings(WidgetTester tester) async {
    await tester.tap(find.byTooltip('Settings'));
    await tester.pumpAndSettle();
  }

  group('export', () {
    testWidgets('password is on by default and must match', (tester) async {
      final backup = FakeBackupRepository();
      final files = FakeBackupFiles();
      await pumpOrbitApp(tester, backup: backup, backupFiles: files);
      await openSettings(tester);
      await tester.tap(find.text('Export a backup'));
      await tester.pumpAndSettle();

      expect(find.text('Protect with password'), findsOneWidget);
      expect(
        find.textContaining('Orbit keeps this password nowhere'),
        findsOneWidget,
      );

      await tester.tap(find.text('Share'));
      await tester.pumpAndSettle();
      expect(find.text('Type a password'), findsOneWidget);

      await tester.enterText(
        find.widgetWithText(TextField, 'Password'),
        'secret',
      );
      await tester.enterText(
        find.widgetWithText(TextField, 'Password again'),
        'secrte',
      );
      await tester.pumpAndSettle();
      expect(find.text('The passwords don’t match'), findsOneWidget);
      expect(backup.exports, isEmpty);

      await tester.enterText(
        find.widgetWithText(TextField, 'Password again'),
        'secret',
      );
      await tester.tap(find.text('Share'));
      await tester.pumpAndSettle();
      expect(backup.exports, ['secret']);
      expect(files.shared, hasLength(1));
      expect(find.text('Backup shared'), findsOneWidget);
      expect(find.text('Export a backup'), findsOneWidget); // the tile again
    });

    testWidgets('without a password it warns, and saves', (tester) async {
      final backup = FakeBackupRepository();
      final files = FakeBackupFiles(canShare: false);
      await pumpOrbitApp(
        tester,
        backup: backup,
        backupFiles: files,
        size: const Size(320, 640),
      );
      await openSettings(tester);
      await tester.tap(find.text('Export a backup'));
      await tester.pumpAndSettle();

      expect(find.text('Share'), findsNothing);
      await tester.tap(find.text('Protect with password'));
      await tester.pumpAndSettle();
      expect(find.textContaining('Anyone who gets the file'), findsOneWidget);

      await tester.tap(find.widgetWithText(FilledButton, 'Save'));
      await tester.pumpAndSettle();
      expect(backup.exports, [null]);
      expect(files.saved, hasLength(1));
      expect(find.text('Backup saved'), findsOneWidget);
    });
  });

  group('import', () {
    testWidgets('password, preview, merge, summary', (tester) async {
      final backup = FakeBackupRepository(password: 'secret');
      final files = FakeBackupFiles(picked: Uint8List(1));
      await pumpOrbitApp(
        tester,
        backup: backup,
        backupFiles: files,
        size: const Size(320, 640),
      );
      await openSettings(tester);
      await tester.tap(find.text('Import a backup'));
      await tester.pumpAndSettle();

      expect(find.text('This backup is protected'), findsOneWidget);
      await tester.enterText(find.byType(TextField), 'nope');
      await tester.tap(find.text('Open'));
      await tester.pumpAndSettle();
      expect(find.text('That password doesn’t open it'), findsOneWidget);

      await tester.enterText(find.byType(TextField), 'secret');
      await tester.tap(find.text('Open'));
      await tester.pumpAndSettle();
      expect(find.text('Import this backup?'), findsOneWidget);
      expect(find.text('1,200 moods'), findsOneWidget);
      expect(find.text('60 people'), findsOneWidget);
      expect(find.text('Made today on another device'), findsOneWidget);
      expect(backup.merges, 0);

      // At phone width the sheet scrolls to its buttons.
      await tester.ensureVisible(find.text('Merge'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Merge'));
      await tester.pumpAndSettle();
      expect(backup.merges, 1);
      expect(find.text('Backup merged'), findsOneWidget);
      expect(find.text('Added 3'), findsOneWidget);
      expect(find.text('Updated 1'), findsOneWidget);
      expect(find.text('Already had 10'), findsOneWidget);

      await tester.tap(find.text('Done'));
      await tester.pumpAndSettle();
      expect(find.text('Backup merged'), findsNothing);
    });

    testWidgets('a file that isn’t a backup offers another', (tester) async {
      final backup = FakeBackupRepository()
        ..failOpen = const InvalidBackupFailure('junk');
      final files = FakeBackupFiles(picked: Uint8List(1));
      await pumpOrbitApp(tester, backup: backup, backupFiles: files);
      await openSettings(tester);
      await tester.tap(find.text('Import a backup'));
      await tester.pumpAndSettle();

      expect(find.textContaining('isn’t an Orbit backup'), findsOneWidget);
      await tester.tap(find.text('Pick another file'));
      await tester.pumpAndSettle();
      expect(files.picks, 2);
      expect(find.text('Import this backup?'), findsOneWidget);
    });

    testWidgets('cancelling the picker closes the sheet', (tester) async {
      final files = FakeBackupFiles();
      await pumpOrbitApp(tester, backupFiles: files);
      await openSettings(tester);
      await tester.tap(find.text('Import a backup'));
      await tester.pumpAndSettle();
      expect(files.picks, 1);
      expect(find.text('Opening…'), findsNothing);
      expect(find.byType(BottomSheet), findsNothing);
    });
  });
}
