import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:orbit_core/testing.dart';
import 'package:package_info_plus/package_info_plus.dart';

import '../../helpers/fake_backup_files.dart';
import '../../helpers/pump_orbit_app.dart';

void main() {
  testWidgets('sections in order, at phone width', (tester) async {
    // A tall phone: every section on screen at once.
    await pumpOrbitApp(tester, size: const Size(320, 1100));
    await tester.tap(find.byTooltip('Settings'));
    await tester.pumpAndSettle();

    final labels = ['APPEARANCE', 'SYNC', 'BACKUP', 'YOUR DATA', 'ABOUT'];
    double top(String label) => tester.getTopLeft(find.text(label)).dy;
    for (var i = 1; i < labels.length; i++) {
      expect(top(labels[i - 1]), lessThan(top(labels[i])));
    }
    expect(tester.takeException(), isNull);
  });

  testWidgets('the export row says when the last backup was', (tester) async {
    final clock = FakeClock(nowUtc: DateTime.utc(2026, 12, 16, 9));
    final backup = FakeBackupRepository(clock: clock);
    await pumpOrbitApp(
      tester,
      clock: clock,
      backup: backup,
      backupFiles: FakeBackupFiles(),
    );
    await tester.tap(find.byTooltip('Settings'));
    await tester.pumpAndSettle();
    expect(find.text('No backup yet'), findsOneWidget);

    await tester.tap(find.text('Export a backup'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Protect with password'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Share'));
    await tester.pumpAndSettle();
    expect(find.text('Last backup: today'), findsOneWidget);
  });

  testWidgets('About shows the version and privacy', (tester) async {
    PackageInfo.setMockInitialValues(
      appName: 'Orbit',
      packageName: 'app.orbit',
      version: '0.1.0',
      buildNumber: '1',
      buildSignature: '',
    );
    await pumpOrbitApp(tester);
    await tester.tap(find.byTooltip('Settings'));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(
      find.text('About Orbit'),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    // Built just below the edge counts as found: bring it fully in.
    await tester.ensureVisible(find.text('About Orbit'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('About Orbit'));
    await tester.pumpAndSettle();

    expect(find.text('Version 0.1.0 (1)'), findsOneWidget);
    expect(find.text('Everything stays on this device'), findsOneWidget);
    expect(find.text('Open-source licences'), findsNothing);
  });
}
