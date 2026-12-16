import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:orbit/presentation/people/widgets/people_list.dart';
import 'package:orbit/presentation/people/widgets/person_details.dart';
import 'package:orbit_core/orbit_core.dart';
import 'package:orbit_core/testing.dart';

import '../../helpers/pump_orbit_app.dart';

void main() {
  final created = DateTime.utc(2026);
  FakePersonRepository people() => FakePersonRepository(
    people: [
      Person(
        id: 'ani',
        name: 'Ani Petrosyan',
        closeness: Score(8),
        createdAt: created,
        notes: 'Loves hiking',
      ),
      Person(
        id: 'ben',
        name: 'Ben Carter',
        closeness: Score(4),
        createdAt: created,
        notes: 'Plays chess',
      ),
    ],
  );

  Future<void> openPeople(WidgetTester tester) async {
    await tester.tap(find.text('People').first);
    await tester.pumpAndSettle();
  }

  testWidgets('wide: a click opens the person beside the list', (
    tester,
  ) async {
    await pumpOrbitApp(
      tester,
      people: people(),
      size: const Size(1280, 800),
    );
    await openPeople(tester);
    expect(find.text('Pick someone'), findsOneWidget);

    await tester.tap(find.text('Ani Petrosyan'));
    await tester.pumpAndSettle();
    expect(find.byType(PeopleList), findsOneWidget);
    expect(find.byType(PersonDetails), findsOneWidget);
    expect(find.text('Loves hiking'), findsOneWidget);
    // The person's page sits right of the list.
    expect(
      tester.getTopLeft(find.byType(PersonDetails)).dx,
      greaterThan(tester.getTopRight(find.byType(PeopleList)).dx),
    );

    await tester.tap(find.text('Ben Carter').first);
    await tester.pumpAndSettle();
    expect(find.text('Plays chess'), findsOneWidget);
    expect(find.text('Loves hiking'), findsNothing);
    // One Add person (under the list), one Log interaction (the person).
    expect(find.text('Add person'), findsOneWidget);
    expect(find.text('Log interaction'), findsOneWidget);
  });

  testWidgets('wide: the filter opens as a dialog', (tester) async {
    await pumpOrbitApp(
      tester,
      people: people(),
      size: const Size(1280, 800),
    );
    await openPeople(tester);
    await tester.tap(find.byTooltip('Filter'));
    await tester.pumpAndSettle();
    expect(find.byType(Dialog), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('phone: a tap opens the person’s own page', (tester) async {
    await pumpOrbitApp(tester, people: people(), size: const Size(320, 640));
    await openPeople(tester);
    await tester.tap(find.text('Ani Petrosyan'));
    await tester.pumpAndSettle();
    expect(find.byType(PersonDetails), findsOneWidget);
    expect(find.byType(PeopleList), findsNothing);
  });
}
