import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:orbit/presentation/people/widgets/people_collapsed_bar.dart';
import 'package:orbit/presentation/people/widgets/people_view_switch.dart';
import 'package:orbit_core/orbit_core.dart';
import 'package:orbit_core/testing.dart';

import '../../helpers/home_tabs.dart';
import '../../helpers/load_inter.dart';
import '../../helpers/pump_orbit_app.dart';

void main() {
  // The slim bar is a close fit; the test font is far wider than Inter.
  setUpAll(loadInter);

  const friend = Tag(id: 'friend', kind: TagKind.role, label: 'friend');
  const kind = Tag(id: 'kind', kind: TagKind.trait, label: 'kind');
  // Midday on 12 December 2026.
  FakeClock clock() => FakeClock(nowUtc: DateTime.utc(2026, 12, 12, 12));
  final created = DateTime.utc(2026);

  ({FakeTagRepository tags, FakePersonRepository people}) seeded() {
    final tags = FakeTagRepository(tags: const [friend, kind]);
    final people = FakePersonRepository(
      tags: tags,
      people: [
        Person(
          id: 'ani',
          name: 'Ani Petrosyan',
          closeness: Score(8),
          desiredCloseness: Score(9),
          createdAt: created,
          tags: const [friend, kind],
          // In two days: shows the birthday mark.
          birthday: PartialDate(day: 14, month: 12, year: 1995),
          metDate: PartialDate(month: 6, year: 2019),
          notes: 'Loves hiking',
        ),
        Person(
          id: 'ben',
          name: 'Ben Carter',
          closeness: Score(4),
          createdAt: created,
        ),
      ],
    );
    return (tags: tags, people: people);
  }

  Future<void> openPeople(WidgetTester tester) async {
    await openPeopleList(tester);
  }

  testWidgets('adding the first person opens their page', (tester) async {
    final people = FakePersonRepository();
    await pumpOrbitApp(tester, clock: clock(), people: people);
    await openPeople(tester);

    expect(find.text('No one here yet'), findsOneWidget);
    await tester.tap(find.widgetWithText(FilledButton, 'Add person'));
    await tester.pumpAndSettle();
    expect(find.text('New person'), findsOneWidget);
    expect(
      tester
          .widget<FilledButton>(find.widgetWithText(FilledButton, 'Save'))
          .onPressed,
      isNull,
    );
    // The short form: the rest waits under More.
    expect(find.text('Groups'), findsOneWidget);
    expect(find.text('Roles'), findsNothing);

    await tester.enterText(find.widgetWithText(TextField, 'Name'), 'Maya');
    await tester.pump();
    await tester.tap(find.widgetWithText(FilledButton, 'Save'));
    await tester.pumpAndSettle();

    expect(people.people.single.name, 'Maya');
    expect(people.people.single.closeness, Score(5));
    expect(find.text('Maya'), findsOneWidget);
    expect(find.text('Closeness 5 of 10'), findsOneWidget);
    expect(find.text('Nothing more about Maya yet'), findsOneWidget);

    // Back on the map, with Maya on it.
    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(find.bySemanticsLabel('Map of 1 person around you'), findsOneWidget);
    await showPeopleAs(tester, PeopleView.list);
    expect(find.text('Maya'), findsOneWidget);
    expect(find.text('No contact yet'), findsOneWidget);
  });

  testWidgets('rows show last contact and a near birthday; search narrows', (
    tester,
  ) async {
    final data = seeded();
    await pumpOrbitApp(
      tester,
      clock: clock(),
      tags: data.tags,
      people: data.people,
      interactions: FakeInteractionRepository(
        lastContacts: {
          'ben': LocalMoment.fromLocal(
            DateTime(2026, 12, 9, 18),
            Duration.zero,
          ),
        },
      ),
    );
    await openPeople(tester);

    expect(find.text('3 days ago'), findsOneWidget);
    expect(find.byIcon(Icons.cake_outlined), findsOneWidget);

    await tester.enterText(
      find.widgetWithText(TextField, 'Search people'),
      'car',
    );
    await tester.pump();
    expect(find.text('Ben Carter'), findsOneWidget);
    expect(find.text('Ani Petrosyan'), findsNothing);

    await tester.enterText(
      find.widgetWithText(TextField, 'Search people'),
      'zz',
    );
    await tester.pump();
    expect(find.text('No one matches'), findsOneWidget);
  });

  testWidgets('filters narrow the list and show as removable chips', (
    tester,
  ) async {
    final data = seeded();
    await pumpOrbitApp(
      tester,
      clock: clock(),
      tags: data.tags,
      people: data.people,
    );
    await openPeople(tester);

    await tester.tap(find.byTooltip('Filter'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilterChip, 'friend'));
    await tester.pump();
    expect(find.text('Show 1 person'), findsOneWidget);
    await tester.tap(find.text('Show 1 person'));
    await tester.pumpAndSettle();

    expect(find.text('Ben Carter'), findsNothing);
    expect(find.widgetWithText(InputChip, 'friend'), findsOneWidget);

    await tester.tap(find.byTooltip('Remove filter'));
    await tester.pumpAndSettle();
    expect(find.text('Ben Carter'), findsOneWidget);
  });

  testWidgets('a person page shows what is known, and edits save', (
    tester,
  ) async {
    final data = seeded();
    await pumpOrbitApp(
      tester,
      clock: clock(),
      tags: data.tags,
      people: data.people,
    );
    await openPeople(tester);

    await tester.tap(find.text('Ani Petrosyan'));
    await tester.pumpAndSettle();
    expect(find.text('Would like to be closer (9)'), findsOneWidget);
    // How it's going, interactions and connections come first.
    await tester.scrollUntilVisible(find.text('Birthday in 2 days'), 200);
    expect(find.text('Birthday in 2 days'), findsOneWidget);
    expect(find.text('14 December · turns 31 in 2 days'), findsOneWidget);
    expect(find.text('June 2019 · known for 7 years'), findsOneWidget);
    // Recent interactions come first; the last facts are further down.
    await tester.scrollUntilVisible(find.text('Loves hiking'), 200);
    expect(find.text('Loves hiking'), findsOneWidget);

    await tester.tap(find.byTooltip('Edit'));
    await tester.pumpAndSettle();
    expect(find.text('Edit person'), findsOneWidget);
    await tester.enterText(find.widgetWithText(TextField, 'Name'), 'Ani P.');
    await tester.tap(find.widgetWithText(FilledButton, 'Save'));
    await tester.pumpAndSettle();

    // Back on the page, still scrolled down to the facts.
    await tester.scrollUntilVisible(find.text('Ani P.'), -200);
    expect(find.text('Ani P.'), findsOneWidget);
    expect(data.people.people.first.name, 'Ani P.');
  });

  testWidgets('a birthday can be just a year', (tester) async {
    final data = seeded();
    await pumpOrbitApp(
      tester,
      clock: clock(),
      tags: data.tags,
      people: data.people,
      size: const Size(320, 640),
    );
    await openPeople(tester);
    await tester.tap(find.text('Add person'));
    await tester.pumpAndSettle();
    await tester.enterText(find.widgetWithText(TextField, 'Name'), 'Sam');

    final list = find.byType(ListView).last;
    await tester.dragUntilVisible(
      find.text('More'),
      list,
      const Offset(0, -100),
    );
    await tester.ensureVisible(find.text('More'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('More'));
    await tester.pumpAndSettle();

    final year = find.widgetWithText(TextField, 'Year').first;
    await tester.dragUntilVisible(year, list, const Offset(0, -200));
    await tester.ensureVisible(year);
    await tester.enterText(year, '1990');
    await tester.pumpAndSettle();
    expect(find.text('1990 · turns 36 this year'), findsOneWidget);
    await tester.tap(find.widgetWithText(FilledButton, 'Save'));
    await tester.pumpAndSettle();
    expect(data.people.people.last.birthday, PartialDate(year: 1990));
  });

  testWidgets('More stays open while a date in it needs fixing', (
    tester,
  ) async {
    final data = seeded();
    await pumpOrbitApp(
      tester,
      clock: clock(),
      tags: data.tags,
      people: data.people,
      size: const Size(320, 640),
    );
    await openPeople(tester);
    await tester.tap(find.text('Add person'));
    await tester.pumpAndSettle();
    await tester.enterText(find.widgetWithText(TextField, 'Name'), 'Sam');

    final list = find.byType(ListView).last;
    Future<void> showMore() async {
      await tester.dragUntilVisible(
        find.text('More'),
        list,
        const Offset(0, -100),
      );
      await tester.ensureVisible(find.text('More'));
      await tester.pumpAndSettle();
    }

    await showMore();
    expect(find.textContaining('interests, appearance, notes'), findsOneWidget);
    await tester.tap(find.text('More'));
    await tester.pumpAndSettle();
    expect(find.text('How close would you like to be?'), findsOneWidget);

    final year = find.widgetWithText(TextField, 'Year').first;
    await tester.dragUntilVisible(year, list, const Offset(0, -200));
    await tester.ensureVisible(year);
    await tester.enterText(year, '19');
    await tester.pumpAndSettle();
    expect(
      tester
          .widget<FilledButton>(find.widgetWithText(FilledButton, 'Save'))
          .onPressed,
      isNull,
    );
    await tester.dragUntilVisible(
      find.text('More'),
      list,
      const Offset(0, 200),
    );
    await tester.ensureVisible(find.text('More'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('More'));
    await tester.pumpAndSettle();
    expect(find.text('How close would you like to be?'), findsOneWidget);
  });

  testWidgets('closing the form with edits asks first', (tester) async {
    final data = seeded();
    await pumpOrbitApp(
      tester,
      clock: clock(),
      tags: data.tags,
      people: data.people,
    );
    await openPeople(tester);
    await tester.tap(find.text('Add person'));
    await tester.pumpAndSettle();

    await tester.enterText(find.widgetWithText(TextField, 'Name'), 'Sam');
    await tester.tap(find.byTooltip('Close'));
    await tester.pumpAndSettle();
    expect(find.text('Discard changes?'), findsOneWidget);

    await tester.tap(find.text('Keep editing'));
    await tester.pumpAndSettle();
    expect(find.text('New person'), findsOneWidget);

    await tester.tap(find.byTooltip('Close'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Discard'));
    await tester.pumpAndSettle();
    expect(find.text('New person'), findsNothing);
    expect(data.people.people, hasLength(2));
  });

  testWidgets('archiving can be undone, and archived people are filtered', (
    tester,
  ) async {
    final data = seeded();
    await pumpOrbitApp(
      tester,
      clock: clock(),
      tags: data.tags,
      people: data.people,
    );
    await openPeople(tester);
    await tester.tap(find.text('Ben Carter'));
    await tester.pumpAndSettle();

    await tester.tap(find.byTooltip('More'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Archive'));
    await tester.pumpAndSettle();
    expect(find.text('Ben Carter archived'), findsOneWidget);
    expect(find.text('Archived. Their history stays.'), findsOneWidget);

    await tester.tap(find.text('Undo'));
    await tester.pumpAndSettle();
    expect(data.people.people.last.isArchived, isFalse);

    await tester.tap(find.byTooltip('More'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Archive'));
    await tester.pumpAndSettle();
    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(find.text('Ben Carter'), findsNothing);
  });

  testWidgets('fits a narrow phone', (tester) async {
    final data = seeded();
    await pumpOrbitApp(
      tester,
      clock: clock(),
      tags: data.tags,
      people: data.people,
      size: const Size(320, 640),
    );
    await openPeople(tester);
    expect(find.text('Ani Petrosyan'), findsOneWidget);

    await tester.tap(find.byTooltip('Filter'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Show 2 people'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Ani Petrosyan'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Edit'));
    await tester.pumpAndSettle();
    // More is open: Ani has details in it.
    await tester.dragUntilVisible(
      find.text('How you met'),
      find.byType(ListView),
      const Offset(0, -300),
    );
    await tester.pumpAndSettle();
    // Overflow anywhere above would have failed the test.
    expect(find.text('How you met'), findsOneWidget);
  });

  testWidgets('scrolled down, a slim bar replaces the title and search', (
    tester,
  ) async {
    final people = FakePersonRepository(
      people: [
        for (var i = 1; i <= 20; i++)
          Person(
            id: 'p$i',
            name: 'Person ${i.toString().padLeft(2, '0')}',
            closeness: Score(5),
            createdAt: created,
          ),
      ],
    );
    await pumpOrbitApp(
      tester,
      clock: clock(),
      people: people,
      size: const Size(320, 640),
    );
    await openPeople(tester);
    final bar = find.byType(PeopleCollapsedBar);
    expect(bar, findsNothing);

    await tester.drag(find.byType(CustomScrollView), const Offset(0, -600));
    await tester.pumpAndSettle();
    expect(bar, findsOneWidget);

    await tester.tap(find.byTooltip('Search people'));
    await tester.pumpAndSettle();
    expect(bar, findsNothing);
    final field = tester.widget<TextField>(
      find.widgetWithText(TextField, 'Search people'),
    );
    expect(field.focusNode?.hasFocus, isTrue);
  });

  testWidgets('the filter sheet closes by dragging it down or the close '
      'button, keeping the filters as they were', (tester) async {
    final data = seeded();
    await pumpOrbitApp(
      tester,
      clock: clock(),
      tags: data.tags,
      people: data.people,
    );
    await openPeople(tester);

    await tester.tap(find.byTooltip('Filter'));
    await tester.pumpAndSettle();
    expect(find.text('Filter people'), findsOneWidget);
    // Dragged on the list itself, not only the handle.
    await tester.drag(find.text('Filter people'), const Offset(0, 500));
    await tester.pumpAndSettle();
    expect(find.text('Filter people'), findsNothing);

    await tester.tap(find.byTooltip('Filter'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Close'));
    await tester.pumpAndSettle();
    expect(find.text('Filter people'), findsNothing);
    expect(find.text('Ani Petrosyan'), findsOneWidget);
    expect(find.text('Ben Carter'), findsOneWidget);
  });

  testWidgets('tapping outside a field closes the keyboard; scrolling '
      'doesn’t', (tester) async {
    final data = seeded();
    await pumpOrbitApp(
      tester,
      clock: clock(),
      tags: data.tags,
      people: data.people,
    );
    await openPeople(tester);
    final search = find.widgetWithText(TextField, 'Search people');
    bool focused() => tester.widget<TextField>(search).focusNode!.hasFocus;

    await tester.tap(search);
    await tester.pump();
    expect(focused(), isTrue);

    await tester.drag(find.text('Ani Petrosyan'), const Offset(0, -60));
    await tester.pumpAndSettle();
    expect(focused(), isTrue, reason: 'a drag is a scroll, not a tap');

    await tester.tap(
      find.descendant(
        of: find.byType(CustomScrollView),
        matching: find.text('People'),
      ),
      // The title lets the tap through to the page: that's the point.
      warnIfMissed: false,
    );
    await tester.pump();
    expect(focused(), isFalse);
  });
}
