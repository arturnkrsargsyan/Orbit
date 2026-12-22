import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:orbit/presentation/home_shell/widgets/home_tab.dart';
import 'package:orbit/presentation/map/widgets/map_hit_test.dart';
import 'package:orbit/presentation/map/widgets/map_legend.dart';
import 'package:orbit/presentation/map/widgets/map_minimap.dart';
import 'package:orbit/presentation/map/widgets/map_tools.dart';
import 'package:orbit/presentation/map/widgets/map_view.dart';
import 'package:orbit/presentation/people/person_screen.dart';
import 'package:orbit/presentation/people/widgets/people_header.dart';
import 'package:orbit_core/orbit_core.dart';
import 'package:orbit_core/testing.dart';

import '../../helpers/home_tabs.dart';
import '../../helpers/pump_orbit_app.dart';

void main() {
  Person person(String id, int closeness) => Person(
    id: id,
    name: '${id[0].toUpperCase()}${id.substring(1)} Hart',
    closeness: Score(closeness),
    createdAt: DateTime.utc(2026),
  );

  Future<void> openMap(
    WidgetTester tester, {
    List<Person> people = const [],
    List<(String, String)> related = const [],
    Size size = const Size(400, 800),
    FakeSettingsRepository? settings,
  }) async {
    final tags = FakeTagRepository();
    final relations = FakeRelationRepository(tags: tags);
    if (related.isNotEmpty) {
      final label = (await tags.findOrCreate(
        TagKind.relation,
        'friend',
      )).getOrElse((f) => throw StateError(f.message));
      for (final (from, to) in related) {
        await relations.create(
          RelationInput(
            fromPersonId: from,
            toPersonId: to,
            labelTagId: label.id,
          ),
        );
      }
    }
    await pumpOrbitApp(
      tester,
      tags: tags,
      people: FakePersonRepository(tags: tags, people: people),
      relations: relations,
      settings: settings,
      size: size,
    );
    await openTab(tester, HomeTab.people);
  }

  /// Where [id]'s dot is on screen while the camera is at home (zoom 1,
  /// you in the middle).
  Offset dotOf(WidgetTester tester, String id) {
    final view = find.byType(MapView);
    final spot = tester.widget<MapView>(view).layout.spots[id]!;
    return tester.getCenter(view) + Offset(spot.x, spot.y);
  }

  /// A point on the curved line between [a] and [b].
  Offset lineBetween(WidgetTester tester, String a, String b) {
    final from = dotOf(tester, a);
    final to = dotOf(tester, b);
    final middle = (from + to) / 2;
    return (middle + MapHitTest.bendOf(from, to)) / 2;
  }

  // Dan has no connections; Cat sits far out, off a home-zoom screen.
  final family = [
    person('ani', 9),
    person('ben', 8),
    person('cat', 3),
    person('dan', 10),
  ];
  const related = [('ani', 'ben')];

  testWidgets('no people: the same empty page as the list', (tester) async {
    await openMap(tester);
    expect(find.text('No one here yet'), findsOneWidget);
    expect(find.byTooltip('Back to me'), findsNothing);
  });

  testWidgets('people: the map, and you can travel and come back', (
    tester,
  ) async {
    await openMap(
      tester,
      people: [person('ani', 9), person('ben', 5), person('cat', 2)],
    );
    expect(find.bySemanticsLabel('Map of 3 people around you'), findsOneWidget);

    final map = find.bySemanticsLabel('Map of 3 people around you');
    await tester.fling(map, const Offset(-300, 120), 1500);
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Back to me'));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });

  testWidgets('200 people in groups at phone width: no errors', (tester) async {
    String id(int i) => 'p${i.toString().padLeft(3, '0')}';
    await openMap(
      tester,
      size: const Size(320, 640),
      people: [for (var i = 0; i < 200; i++) person(id(i), i % Score.max + 1)],
      // 30 groups of 4, each a chain.
      related: [
        for (var g = 0; g < 30; g++)
          for (var k = 0; k < 3; k++) (id(g * 4 + k), id(g * 4 + k + 1)),
      ],
    );
    expect(
      find.bySemanticsLabel('Map of 200 people around you'),
      findsOneWidget,
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('a tapped dot opens its card; empty space closes it', (
    tester,
  ) async {
    await openMap(tester, people: family, related: related);
    await tester.tapAt(dotOf(tester, 'ani'));
    await tester.pumpAndSettle();
    expect(find.text('Ani Hart'), findsOneWidget);
    expect(find.textContaining('Closeness 9'), findsOneWidget);
    expect(find.textContaining('1 connection'), findsOneWidget);

    // Far from everyone: below you, between the orbits.
    final view = find.byType(MapView);
    await tester.tapAt(tester.getTopLeft(view) + const Offset(30, 200));
    await tester.pumpAndSettle();
    expect(find.text('Ani Hart'), findsNothing);
  });

  testWidgets('Open profile goes to their page', (tester) async {
    await openMap(tester, people: family, related: related);
    await tester.tapAt(dotOf(tester, 'ben'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Open profile'));
    await tester.pumpAndSettle();
    expect(find.byType(PersonScreen), findsOneWidget);
  });

  testWidgets('Connections turns on and off; with none it can’t', (
    tester,
  ) async {
    await openMap(tester, people: family, related: related);
    await tester.tapAt(dotOf(tester, 'ani'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Connections'));
    await tester.pumpAndSettle();
    expect(find.text('Everyone'), findsOneWidget);
    await tester.tap(find.text('Everyone'));
    await tester.pumpAndSettle();
    expect(find.text('Connections'), findsOneWidget);

    await tester.tap(find.byTooltip('Close'));
    // Connections moved the camera; home again, dots are where dotOf
    // says.
    await tester.tap(find.byTooltip('Back to me'));
    await tester.pumpAndSettle();
    await tester.tapAt(dotOf(tester, 'dan'));
    await tester.pumpAndSettle();
    final button = tester.widget<OutlinedButton>(
      find.widgetWithText(OutlinedButton, 'Connections'),
    );
    expect(button.onPressed, isNull);
  });

  testWidgets('with Connections on, tapping someone hops the focus', (
    tester,
  ) async {
    await openMap(tester, people: family, related: related);
    await tester.tapAt(dotOf(tester, 'ani'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Connections'));
    await tester.pumpAndSettle();

    // Connections moved the camera; home again, dots are where dotOf
    // says.
    await tester.tap(find.byTooltip('Back to me'));
    await tester.pumpAndSettle();
    await tester.tapAt(dotOf(tester, 'ben'));
    await tester.pumpAndSettle();
    expect(find.text('Ben Hart'), findsOneWidget);
    expect(find.text('Everyone'), findsOneWidget);
  });

  testWidgets('a tapped line shows its sentence; closing it brings the '
      'person back', (tester) async {
    await openMap(tester, people: family, related: related);
    await tester.tapAt(dotOf(tester, 'ani'));
    await tester.pumpAndSettle();
    await tester.tapAt(lineBetween(tester, 'ani', 'ben'));
    await tester.pumpAndSettle();
    expect(
      find.bySemanticsLabel('Ani Hart is Ben Hart’s friend'),
      findsOneWidget,
    );
    await tester.tap(find.byTooltip('Close'));
    await tester.pumpAndSettle();
    expect(find.text('Ani Hart'), findsOneWidget);
  });

  testWidgets('search flies to someone and opens their card', (tester) async {
    await openMap(tester, people: family, related: related);
    await tester.tap(find.byTooltip('Find someone'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'ca');
    await tester.pumpAndSettle();
    expect(find.text('Ani Hart'), findsNothing);
    await tester.tap(find.text('Cat Hart'));
    await tester.pumpAndSettle();
    expect(find.text('Cat Hart'), findsOneWidget);
    expect(find.textContaining('Closeness 3'), findsOneWidget);
  });

  testWidgets('the card fits a phone width', (tester) async {
    await openMap(
      tester,
      size: const Size(320, 640),
      people: [
        Person(
          id: 'long',
          name: 'Alexandria Montgomery-Fitzgerald',
          // The closest orbit, so the dot is on a narrow screen.
          closeness: Score(10),
          createdAt: DateTime.utc(2026),
        ),
      ],
    );
    await tester.tapAt(dotOf(tester, 'long'));
    await tester.pumpAndSettle();
    expect(find.text('Open profile'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('the map runs under the title; the legend, the minimap and '
      'Back to me keep clear of each other', (tester) async {
    await openMap(
      tester,
      people: family,
      related: related,
      size: const Size(320, 640),
    );
    final map = tester.getRect(find.byType(MapView));
    expect(map.top, lessThanOrEqualTo(tester.getRect(find.text('People')).top));
    final corners = [
      tester.getRect(find.byType(PeopleHeader)),
      tester.getRect(find.byType(MapMinimap)),
      tester.getRect(find.byType(MapTools)),
      tester.getRect(find.byType(MapLegend)),
      tester.getRect(find.byTooltip('Back to me')),
    ];
    for (final (i, a) in corners.indexed) {
      for (final b in corners.skip(i + 1)) {
        expect(a.overlaps(b), isFalse, reason: '$a and $b');
      }
    }
  });

  testWidgets('the legend closes to an icon, and stays closed', (tester) async {
    final settings = FakeSettingsRepository();
    await openMap(tester, people: family, settings: settings);
    expect(find.text('Not sure yet'), findsOneWidget);
    await tester.tap(find.byTooltip('Close legend'));
    await tester.pumpAndSettle();
    expect(find.text('Not sure yet'), findsNothing);
    expect(settings.mapLegendOpen, isFalse);

    // The next time Orbit opens.
    await openMap(tester, people: family, settings: settings);
    expect(find.text('Not sure yet'), findsNothing);
    await tester.tap(find.byTooltip('What the map shows'));
    await tester.pumpAndSettle();
    expect(find.text('Not sure yet'), findsOneWidget);
    expect(settings.mapLegendOpen, isTrue);
  });

  testWidgets('an open card takes the legend’s place', (tester) async {
    await openMap(tester, people: family, related: related);
    await tester.tapAt(dotOf(tester, 'ani'));
    await tester.pumpAndSettle();
    expect(find.byType(MapLegend), findsNothing);
    await tester.tap(find.byTooltip('Close'));
    await tester.pumpAndSettle();
    expect(find.byType(MapLegend), findsOneWidget);
  });

  testWidgets('adding a person starts from the map', (tester) async {
    await openMap(tester, people: family);
    await tester.tap(find.byTooltip('Add person'));
    await tester.pumpAndSettle();
    expect(find.text('New person'), findsOneWidget);
  });

  testWidgets('the card shows each fact as a pill', (tester) async {
    await openMap(tester, people: family, related: related);
    await tester.tapAt(dotOf(tester, 'ani'));
    await tester.pumpAndSettle();
    expect(find.text('Friends · 2'), findsOneWidget);
    expect(find.text('Closeness 9'), findsOneWidget);
    expect(find.text('Not met yet'), findsOneWidget);
    expect(find.text('Not enough data yet'), findsOneWidget);
    expect(find.text('1 connection'), findsOneWidget);
  });

  group('groups (D048)', () {
    const lll = Tag(id: 'lll', kind: TagKind.group, label: 'LLL');
    const work = Tag(id: 'work', kind: TagKind.group, label: 'Work');
    final grouped = [
      person('ani', 9).copyWith(tags: const [lll, work]),
      person('ben', 8).copyWith(tags: const [lll]),
      // Close enough to be on screen at home zoom.
      person('tom', 10),
    ];
    // Tom has no group: his relation to Ani doesn't put him on LLL.
    const toAni = [('tom', 'ani')];

    testWidgets('the card names the island and the other groups', (
      tester,
    ) async {
      await openMap(tester, people: grouped, related: toAni);
      await tester.tapAt(dotOf(tester, 'ani'));
      await tester.pumpAndSettle();
      expect(find.text('LLL · 2'), findsOneWidget);
      expect(find.text('Also in Work'), findsOneWidget);
      expect(find.text('1 connection'), findsOneWidget);
    });

    testWidgets('someone without a group stays off the island', (tester) async {
      await openMap(tester, people: grouped, related: toAni);
      await tester.tapAt(dotOf(tester, 'tom'));
      await tester.pumpAndSettle();
      expect(find.text('Tom Hart'), findsOneWidget);
      expect(find.textContaining('LLL'), findsNothing);
      expect(find.text('1 connection'), findsOneWidget);
    });
  });

  group('filters', () {
    const colleague = Tag(
      id: 'colleague',
      kind: TagKind.role,
      label: 'colleague',
    );
    const friend = Tag(id: 'friend', kind: TagKind.role, label: 'friend');
    final tagged = [
      person('ani', 9).copyWith(tags: const [colleague]),
      person('ben', 8).copyWith(tags: const [friend]),
      person('dan', 10),
    ];

    Future<void> filterBy(WidgetTester tester, String chip) async {
      await tester.tap(find.byTooltip('Filter'));
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(FilterChip, chip));
      await tester.pumpAndSettle();
    }

    testWidgets('a tag makes its people stand out, and clears from the map', (
      tester,
    ) async {
      await openMap(tester, people: tagged);
      await filterBy(tester, 'colleague');
      // The sheet only offers tags someone on the map has.
      expect(find.widgetWithText(FilterChip, 'friend'), findsOneWidget);
      await tester.tap(find.text('Show 1 person'));
      await tester.pumpAndSettle();
      expect(find.text('1 of 3 stand out'), findsOneWidget);

      await tester.tap(find.byTooltip('Show everyone'));
      await tester.pumpAndSettle();
      expect(find.textContaining('stand out'), findsNothing);
    });

    testWidgets('last seen and Clear all; nothing about archived people', (
      tester,
    ) async {
      await openMap(tester, people: tagged);
      await tester.tap(find.byTooltip('Filter'));
      await tester.pumpAndSettle();
      expect(find.text('Show archived people'), findsNothing);
      // Nobody has been met: all are "not in 3 months".
      await tester.ensureVisible(find.text('Not in 3 months'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Not in 3 months'));
      await tester.pumpAndSettle();
      expect(find.text('Show 3 people'), findsOneWidget);
      await tester.tap(find.text('In the last month'));
      await tester.pumpAndSettle();
      expect(find.text('Show 0 people'), findsOneWidget);
      await tester.tap(find.text('Clear all'));
      await tester.pumpAndSettle();
      expect(find.text('Show 3 people'), findsOneWidget);
    });

    testWidgets('the filter row fits a phone width', (tester) async {
      await openMap(tester, people: tagged, size: const Size(320, 640));
      await filterBy(tester, 'colleague');
      await tester.tap(find.text('Show 1 person'));
      await tester.pumpAndSettle();
      expect(find.text('1 of 3 stand out'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  });
}
