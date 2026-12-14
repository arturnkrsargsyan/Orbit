import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:orbit_core/orbit_core.dart';
import 'package:orbit_core/testing.dart';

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
      size: size,
    );
    await tester.tap(find.text('Map'));
    await tester.pumpAndSettle();
  }

  testWidgets('no people: the empty orbit', (tester) async {
    await openMap(tester);
    expect(find.text('Your orbit is empty'), findsOneWidget);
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
}
