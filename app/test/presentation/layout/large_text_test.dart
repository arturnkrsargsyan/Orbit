import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:orbit/application/mood_widget/widget_setup.dart';
import 'package:orbit/presentation/home_shell/widgets/home_tab.dart';
import 'package:orbit_core/orbit_core.dart';
import 'package:orbit_core/testing.dart';

import '../../helpers/fake_reminder_notifications.dart';
import '../../helpers/fake_widget_setup.dart';
import '../../helpers/home_tabs.dart';
import '../../helpers/load_inter.dart';
import '../../helpers/pump_orbit_app.dart';
import '../../helpers/settings_pages.dart';
import '../insights/insights_helpers.dart';

/// The main screens on the narrowest phone with the text at its largest.
/// An overflow anywhere fails the test by itself.
void main() {
  /// Android's largest font size.
  const largest = 2.0;
  const narrow = Size(320, 640);

  setUpAll(loadInter);

  Future<InsightsWorld> seeded() async {
    final world = InsightsWorld(
      people: [
        testPerson('Alexandra', closeness: 8, desired: 10),
        testPerson('Ben', closeness: 7),
      ],
    );
    final argument = await world.tag(TagKind.interaction, 'argument');
    final interrupted = await world.tag(TagKind.mistake, 'interrupted');
    final tired = await world.tag(TagKind.mood, 'exhausted');
    for (var day = 0; day < 40; day += 2) {
      await world.mood(day, 3 + day % 7, tagIds: {tired});
      await world.interactions.create(
        InteractionInput(
          moment: daysAgo(day, hour: 11),
          participantIds: {day < 20 ? 'alexandra' : 'ben'},
          rating: Score(4 + day % 5),
          doDifferently:
              'Let her finish before answering, and ask one more question '
              'about how the move is going.',
          tagIds: {argument, interrupted},
          moodAfter: MoodAfterInput(
            score: Score(5 + day % 5),
            note: 'Lighter than before, glad we talked it through.',
          ),
        ),
      );
    }
    await world.plan(PlanStatus.done, {'ben'});
    await world.plan(PlanStatus.open, {'alexandra'});
    return world;
  }

  void enlarge(WidgetTester tester) {
    tester.platformDispatcher.textScaleFactorTestValue = largest;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
  }

  Future<void> open(WidgetTester tester) async {
    enlarge(tester);
    await (await seeded()).open(tester, size: narrow);
  }

  /// Drags the page on screen to its end, laying out everything on it.
  Future<void> scrollThrough(WidgetTester tester) async {
    for (var i = 0; i < 25; i++) {
      await tester.dragFrom(const Offset(20, 400), const Offset(0, -300));
      await tester.pump(const Duration(milliseconds: 50));
    }
    await tester.pumpAndSettle();
  }

  testWidgets('Today', (tester) async {
    await open(tester);
    await openTab(tester, HomeTab.today);
    await scrollThrough(tester);
  });

  testWidgets('People and a person', (tester) async {
    await open(tester);
    await openPeopleList(tester);
    await tester.tap(find.text('Alexandra').first);
    await tester.pumpAndSettle();
    await scrollThrough(tester);
  });

  testWidgets('the person form', (tester) async {
    await open(tester);
    await openPeopleList(tester);
    await tester.tap(find.byIcon(Icons.person_add_alt_1_outlined).last);
    await tester.pumpAndSettle();
    await scrollThrough(tester);
  });

  testWidgets('the interaction form', (tester) async {
    await open(tester);
    await openTab(tester, HomeTab.today);
    await tester.tap(find.text('Log interaction').last);
    await tester.pumpAndSettle();
    await scrollThrough(tester);
  });

  for (final tab in ['Overview', 'Mood', 'People', 'Habits']) {
    testWidgets('Insights: $tab', (tester) async {
      await open(tester);
      if (tab != 'Overview') await openInsightsTab(tester, tab);
      await scrollThrough(tester);
    });
  }

  testWidgets('the map with its legend and a card', (tester) async {
    await open(tester);
    await openTab(tester, HomeTab.people);
    expect(find.text('Lifts you'), findsOneWidget);
    await tester.tap(find.byTooltip('Find someone'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(ListTile, 'Alexandra'));
    await tester.pumpAndSettle();
    expect(find.text('Open profile'), findsOneWidget);
  });

  testWidgets('Settings', (tester) async {
    await open(tester);
    await openTab(tester, HomeTab.today);
    await openSettings(tester);
    await scrollThrough(tester);
  });

  for (final page in ['Widget', 'Appearance', 'Backup', 'Sync', 'About']) {
    testWidgets('Settings: $page', (tester) async {
      await open(tester);
      await openTab(tester, HomeTab.today);
      await openSettingsPage(tester, page);
      await scrollThrough(tester);
    });
  }

  testWidgets('Settings: Reminders, everything on and in the way', (
    tester,
  ) async {
    enlarge(tester);
    await pumpOrbitApp(
      tester,
      settings: FakeSettingsRepository(
        reminders: const ReminderSettings(
          suggested: true,
          dailyOn: true,
          checkInsOn: true,
          followUpOn: true,
        ),
      ),
      reminderNotifications: FakeReminderNotifications(allowed: false),
      widgetSetup: FakeWidgetSetup(
        onHomeScreen: true,
        autostartState: AutostartState.unknown,
      ),
      size: narrow,
    );
    if (find.text('I’ve allowed it').evaluate().isNotEmpty) {
      await tester.tap(find.text('I’ve allowed it'));
      await tester.pumpAndSettle();
    }
    await openSettingsPage(tester, 'Reminders');
    expect(find.text('Allow Autostart'), findsOneWidget);
    await scrollThrough(tester);
  });

  testWidgets('Settings: Tags, and connection labels', (tester) async {
    enlarge(tester);
    await pumpOrbitApp(
      tester,
      tags: FakeTagRepository(
        tags: const [
          Tag(
            id: 'friend',
            kind: TagKind.relation,
            label: 'best friend',
            mutual: true,
          ),
        ],
      ),
      size: narrow,
    );
    await openSettingsPage(tester, 'Tags');
    await scrollThrough(tester);
    await openRow(tester, 'Connection labels');
    expect(find.text('best friend'), findsOneWidget);
    await scrollThrough(tester);
  });
}
