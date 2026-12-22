import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:orbit/presentation/home_shell/widgets/home_tab.dart';
import 'package:orbit/presentation/map/widgets/map_view.dart';
import 'package:orbit/presentation/people/widgets/people_list.dart';
import 'package:orbit/presentation/people/widgets/people_view_switch.dart';
import 'package:orbit_core/orbit_core.dart';
import 'package:orbit_core/testing.dart';

import '../../helpers/home_tabs.dart';
import '../../helpers/pump_orbit_app.dart';

/// People's two views share one search and one set of filters (D054).
void main() {
  const friend = Tag(id: 'friend', kind: TagKind.role, label: 'friend');

  Person person(
    String name,
    int closeness, {
    List<Tag> tags = const [],
    int? desired,
    bool archived = false,
  }) => Person(
    id: name.toLowerCase(),
    name: name,
    closeness: Score(closeness),
    desiredCloseness: desired == null ? null : Score(desired),
    createdAt: DateTime.utc(2026),
    tags: tags,
    archivedAt: archived ? DateTime.utc(2026) : null,
  );

  final everyone = [
    person('Ani', 9, tags: const [friend]),
    person('Ben', 8, desired: 10),
    person('Cleo', 10),
    person('Olga', 5, archived: true),
  ];

  Future<void> open(
    WidgetTester tester, {
    List<Person>? people,
    Size size = const Size(400, 800),
  }) async {
    await pumpOrbitApp(
      tester,
      people: FakePersonRepository(people: people ?? everyone),
      size: size,
    );
    await openTab(tester, HomeTab.people);
  }

  Future<void> choose(WidgetTester tester, String option, String show) async {
    await tester.tap(find.byTooltip('Filter'));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(
      find.text(option),
      100,
      scrollable: find.byType(Scrollable).last,
    );
    await tester.ensureVisible(find.text(option));
    await tester.pumpAndSettle();
    await tester.tap(find.text(option));
    await tester.pumpAndSettle();
    await tester.tap(find.text(show));
    await tester.pumpAndSettle();
  }

  testWidgets('opens on the map; the last choice holds across tabs', (
    tester,
  ) async {
    await open(tester);
    expect(find.byType(MapView), findsOneWidget);
    expect(find.byType(PeopleList), findsNothing);

    await showPeopleAs(tester, PeopleView.list);
    expect(find.byType(PeopleList), findsOneWidget);
    expect(find.byType(MapView), findsNothing);

    await openTab(tester, HomeTab.today);
    await openTab(tester, HomeTab.people);
    expect(find.byType(PeopleList), findsOneWidget);
  });

  testWidgets('a filter set on the map narrows the list, and the other way', (
    tester,
  ) async {
    await open(tester);
    // Desired closeness, which the map couldn't filter by before.
    await choose(tester, 'Want to be closer', 'Show 1 person');
    expect(find.text('1 of 3 stand out'), findsOneWidget);

    await showPeopleAs(tester, PeopleView.list);
    expect(find.text('Ben'), findsOneWidget);
    expect(find.text('Ani'), findsNothing);
    await tester.tap(find.byTooltip('Remove filter'));
    await tester.pumpAndSettle();
    await choose(tester, 'friend', 'Show 1 person');

    await showPeopleAs(tester, PeopleView.map);
    expect(find.text('1 of 3 stand out'), findsOneWidget);
    await tester.tap(find.byTooltip('Show everyone'));
    await tester.pumpAndSettle();
    await showPeopleAs(tester, PeopleView.list);
    expect(find.text('Ani'), findsOneWidget);
    expect(find.text('Ben'), findsOneWidget);
  });

  testWidgets('one search: typed on the map it shows on the list and back', (
    tester,
  ) async {
    await open(tester);
    await tester.tap(find.byTooltip('Find someone'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'be');
    await tester.pumpAndSettle();
    // Closed without picking anyone: the matches stand out.
    await tester.tapAt(const Offset(200, 20));
    await tester.pumpAndSettle();
    expect(find.text('“be” · 1 of 3'), findsOneWidget);

    await showPeopleAs(tester, PeopleView.list);
    final field = find.widgetWithText(TextField, 'be');
    expect(field, findsOneWidget);
    expect(find.text('Ben'), findsOneWidget);
    expect(find.text('Ani'), findsNothing);
    await tester.enterText(field, 'ani');
    await tester.pumpAndSettle();

    await showPeopleAs(tester, PeopleView.map);
    expect(find.text('“ani” · 1 of 3'), findsOneWidget);
    // Picking someone ends the search.
    await tester.tap(find.byTooltip('Find someone'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(ListTile, 'Ani'));
    await tester.pumpAndSettle();
    expect(find.textContaining('of 3'), findsNothing);
    expect(find.text('Open profile'), findsOneWidget);
  });

  testWidgets('archived people are the list’s own filter', (tester) async {
    await open(tester);
    await showPeopleAs(tester, PeopleView.list);
    await choose(tester, 'Show archived people', 'Show 1 person');
    expect(find.text('Olga'), findsOneWidget);

    // The map never shows them, so it has no filter on.
    await showPeopleAs(tester, PeopleView.map);
    expect(find.textContaining('stand out'), findsNothing);
    expect(find.bySemanticsLabel('Map of 3 people around you'), findsOneWidget);
    // Filtering here leaves the list's choice alone.
    await choose(tester, 'friend', 'Show 1 person');
    await tester.tap(find.byTooltip('Show everyone'));
    await tester.pumpAndSettle();
    await showPeopleAs(tester, PeopleView.list);
    expect(find.text('Olga'), findsOneWidget);
  });

  testWidgets('everyone archived: the map leads to them on the list', (
    tester,
  ) async {
    await open(tester, people: [person('Olga', 5, archived: true)]);
    expect(find.text('Everyone is archived'), findsOneWidget);
    await tester.tap(find.text('Show archived'));
    await tester.pumpAndSettle();
    expect(find.byType(PeopleList), findsOneWidget);
    expect(find.text('Olga'), findsOneWidget);
  });

  testWidgets('wide: the map fills the tab and the switch stays put', (
    tester,
  ) async {
    await open(tester, size: const Size(1280, 800));
    final rail = tester.getRect(find.byType(NavigationRail));
    final map = tester.getRect(find.byType(MapView));
    expect(map.width, closeTo(1280 - rail.right, 1));

    final onMap = tester.getRect(find.byType(PeopleViewSwitch));
    await showPeopleAs(tester, PeopleView.list);
    expect(tester.getRect(find.byType(PeopleViewSwitch)), onMap);
  });
}
