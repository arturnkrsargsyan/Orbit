import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:orbit/presentation/settings/widgets/settings_row.dart';

/// Settings' row called [title], or the same on a page behind it.
Finder settingsRow(String title) => find.widgetWithText(SettingsRow, title);

/// Opens Settings from Today or the side rail.
Future<void> openSettings(WidgetTester tester) async {
  await tester.tap(find.byTooltip('Settings'));
  await tester.pumpAndSettle();
}

/// Opens the page behind the row called [title].
Future<void> openRow(WidgetTester tester, String title) =>
    scrollToAndTap(tester, settingsRow(title));

/// From Today straight to the page behind Settings' row called [title].
Future<void> openSettingsPage(WidgetTester tester, String title) async {
  await openSettings(tester);
  await openRow(tester, title);
}

/// Scrolls to [finder], brings it fully in and taps it.
Future<void> scrollToAndTap(WidgetTester tester, Finder finder) async {
  await tester.scrollUntilVisible(
    finder,
    200,
    scrollable: find.byType(Scrollable).last,
  );
  // Built just below the edge counts as found.
  await tester.ensureVisible(finder);
  await tester.pumpAndSettle();
  await tester.tap(finder);
  await tester.pumpAndSettle();
}
