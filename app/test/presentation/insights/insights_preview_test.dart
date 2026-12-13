import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:orbit_core/orbit_core.dart';
import 'package:orbit_core/testing.dart';

import '../../helpers/pump_orbit_app.dart';

void main() {
  testWidgets('Settings opens every insight as text, on a narrow phone', (
    tester,
  ) async {
    final clock = FakeClock(nowUtc: DateTime.utc(2026, 12, 12, 12));
    final tags = FakeTagRepository();
    final moods = FakeMoodRepository(tags: tags);
    final interactions = FakeInteractionRepository(tags: tags, moods: moods);
    for (var d = 1; d <= 3; d++) {
      await interactions.create(
        InteractionInput(
          moment: LocalMoment.fromLocal(
            DateTime(2026, 12, 12 - d * 3, 12),
            Duration.zero,
          ),
          participantIds: {'ani'},
          rating: Score(8),
        ),
      );
    }
    await pumpOrbitApp(
      tester,
      clock: clock,
      tags: tags,
      moods: moods,
      interactions: interactions,
      people: FakePersonRepository(
        tags: tags,
        people: [
          Person(
            id: 'ani',
            name: 'Ani',
            closeness: Score(6),
            desiredCloseness: Score(9),
            createdAt: DateTime.utc(2026),
          ),
          Person(
            id: 'zara',
            name: 'Zara',
            closeness: Score(9),
            createdAt: DateTime.utc(2026),
          ),
        ],
      ),
      size: const Size(320, 640),
    );

    await tester.tap(find.byTooltip('Settings'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Insights preview'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Insights preview'));
    await tester.pumpAndSettle();

    expect(find.text('Weekly summary'), findsOneWidget);
    expect(
      find.textContaining('Last 7 days ('),
      findsOneWidget,
      reason: 'one interaction is enough for a summary',
    );
    final rating = find.textContaining('rating · 8.0 (3, 0 in a group)');
    await tester.scrollUntilVisible(
      rating,
      300,
      scrollable: find.byType(Scrollable).first,
    );
    expect(rating, findsOneWidget);

    await tester.scrollUntilVisible(
      find.text('Zara · closeness 9'),
      300,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('Never logged (closeness 7+)'), findsOneWidget);
    // Overflow anywhere above would have failed the test.
  });
}
