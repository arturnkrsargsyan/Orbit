import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:orbit/application/mood_widget/widget_setup.dart';
import 'package:orbit/presentation/settings/widgets/settings_card.dart';
import 'package:orbit/presentation/settings/widgets/settings_row.dart';
import 'package:orbit_core/orbit_core.dart';
import 'package:orbit_core/testing.dart';
import 'package:package_info_plus/package_info_plus.dart';

import '../../helpers/fake_backup_files.dart';
import '../../helpers/fake_mood_widget.dart';
import '../../helpers/fake_reminder_notifications.dart';
import '../../helpers/fake_widget_setup.dart';
import '../../helpers/load_inter.dart';
import '../../helpers/pump_orbit_app.dart';
import '../../helpers/settings_pages.dart';

void main() {
  // Whether a row fits on one line depends on the real letter widths.
  setUpAll(loadInter);

  List<String> cardTitles(WidgetTester tester) => [
    for (final card in tester.widgetList<SettingsCard>(
      find.byType(SettingsCard),
    ))
      card.title!,
  ];

  /// Every row on screen as "name: value".
  List<String> rows(WidgetTester tester) => [
    for (final row in tester.widgetList<SettingsRow>(find.byType(SettingsRow)))
      row.value == null ? row.title : '${row.title}: ${row.value}',
  ];

  testWidgets('three cards of one-line rows with their values, all on one '
      'small phone', (tester) async {
    final clock = FakeClock(nowUtc: DateTime.utc(2026, 12, 16, 9));
    await pumpOrbitApp(
      tester,
      clock: clock,
      settings: FakeSettingsRepository(
        theme: ThemePreference.dark,
        syncOnOpen: SyncOnOpen.automatically,
        reminders: const ReminderSettings(suggested: true, dailyOn: true),
      ),
      reminderNotifications: FakeReminderNotifications(),
      sync: FakeSyncRepository(
        paired: const [PairedDevice(deviceId: 'pc', name: 'My PC')],
      ),
      size: const Size(320, 640),
    );
    await openSettings(tester);

    expect(cardTitles(tester), ['Everyday', 'Your data', 'Orbit']);
    expect(rows(tester), [
      'Reminders: 2 a day',
      'Widget: Added',
      'Appearance: Dark',
      'Tags',
      'Backup: Never',
      'Sync: My PC',
      'About',
    ]);
    for (final row in find.byType(SettingsRow).evaluate()) {
      expect(row.size!.height, 56, reason: 'one line: ${row.widget}');
    }
    expect(tester.takeException(), isNull);
  });

  testWidgets('on Windows the first card holds Appearance alone', (
    tester,
  ) async {
    await pumpOrbitApp(
      tester,
      moodWidget: FakeMoodWidget(isSupported: false),
      size: const Size(1200, 800),
    );
    await openSettings(tester);
    expect(rows(tester).take(2), ['Appearance: System', 'Tags']);
  });

  testWidgets('a widget whose taps are blocked says so', (tester) async {
    await pumpOrbitApp(
      tester,
      settings: FakeSettingsRepository(
        widgetPrompts: WidgetPrompts(
          suggested: true,
          autostartQuietUntil: DateTime.utc(2027),
        ),
      ),
      widgetSetup: FakeWidgetSetup(
        onHomeScreen: true,
        autostartState: AutostartState.blocked,
      ),
    );
    await openSettings(tester);
    expect(rows(tester), contains('Widget: Autostart off'));
  });

  testWidgets('a backup made on its page shows there and on the row', (
    tester,
  ) async {
    final clock = FakeClock(nowUtc: DateTime.utc(2026, 12, 16, 9));
    await pumpOrbitApp(
      tester,
      clock: clock,
      backup: FakeBackupRepository(clock: clock),
      backupFiles: FakeBackupFiles(),
    );
    await openSettingsPage(tester, 'Backup');
    expect(find.text('No backup yet'), findsOneWidget);
    // Clear all data is the last thing on the page, in its own card.
    expect(
      tester.getTopLeft(find.text('Clear all data')).dy,
      greaterThan(tester.getBottomLeft(find.byType(SettingsCard).first).dy),
    );

    await tester.tap(find.text('Export a backup'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Protect with password'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Share'));
    await tester.pumpAndSettle();
    expect(find.text('Last backup: today'), findsOneWidget);

    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(rows(tester), contains('Backup: Today'));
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
    await openSettingsPage(tester, 'About');

    expect(find.text('Version 0.1.0 (1)'), findsOneWidget);
    expect(find.text('Everything stays on this device'), findsOneWidget);
    expect(find.text('Open-source licences'), findsNothing);
  });
}
