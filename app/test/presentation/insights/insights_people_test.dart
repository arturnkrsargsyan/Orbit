import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:orbit/presentation/insights/people/person_effect_row.dart';
import 'package:orbit/presentation/insights/visuals/funnel_chart.dart';
import 'package:orbit_core/orbit_core.dart';

import 'insights_helpers.dart';

void main() {
  /// Ani: 3 times just the two of you (mood 5 → 6, rated 6) and 3 times
  /// with Ben too (5 → 8, rated 9). Cleo and Dan: nothing logged.
  Future<InsightsWorld> peopleWorld() async {
    final world = InsightsWorld(
      people: [
        testPerson('Ani', closeness: 6, desired: 9),
        testPerson('Ben'),
        testPerson('Cleo', closeness: 8),
        testPerson('Dan', closeness: 5),
      ],
    );
    for (var day = 2; day <= 7; day++) {
      final group = day > 4;
      await world.mood(day, 5, hour: 11);
      await world.talk(
        day,
        group ? {'ani', 'ben'} : {'ani'},
        rating: group ? 9 : 6,
      );
      await world.mood(day, group ? 8 : 6, hour: 13);
    }
    return world;
  }

  testWidgets('who lifts you, with the group share and the split', (
    tester,
  ) async {
    final world = await peopleWorld();
    await world.open(tester);
    await openInsightsTab(tester, 'People');

    Finder inRows(String text) => find.descendant(
      of: find.byType(PersonEffectRow),
      matching: find.text(text),
    );

    // Ani and Ben seen this week; Cleo and Dan not in 90 days.
    Finder inFunnel(String text) => find.descendant(
      of: find.byType(FunnelChart),
      matching: find.text(text),
    );
    expect(find.text('Everyone'), findsOneWidget);
    expect(inFunnel('4'), findsOneWidget);
    expect(inFunnel('2'), findsNWidgets(3));

    await scrollToInsight(tester, find.text('Lifts you'));
    expect(inRows('+2.0'), findsOneWidget);
    expect(inRows('Based on 6 interactions · 3 in a group'), findsOneWidget);
    // Ben: only the 3 in a group, so no split.
    expect(inRows('+3.0'), findsOneWidget);
    expect(find.text('Based on 3 interactions · 3 in a group'), findsOneWidget);
    // Ben's 3 make an early sign; Ani's 6 a finding.
    expect(inRows('Early sign'), findsOneWidget);
    await tester.tap(inRows('Early sign'));
    await tester.pumpAndSettle();
    expect(find.textContaining('This one: 3 of 5.'), findsOneWidget);
    await tester.tapAt(const Offset(10, 10));
    await tester.pumpAndSettle();

    // Ben (+3.0) comes first; Ani's row is the second.
    await tester.tap(find.byTooltip('More').at(1));
    await tester.pumpAndSettle();
    expect(inRows('Before'), findsOneWidget);
    expect(inRows('5.0'), findsOneWidget);
    expect(inRows('After'), findsOneWidget);
    expect(inRows('7.0'), findsOneWidget);
    expect(find.text('Just you two: +1.0 · In a group: +3.0'), findsOneWidget);
    expect(find.text('Just you two: 6.0 · In a group: 9.0'), findsOneWidget);
  });

  testWidgets('never logged, with the closeness filter', (tester) async {
    final world = await peopleWorld();
    await world.open(tester);
    await openInsightsTab(tester, 'People');

    await scrollToInsight(tester, find.text('Never logged'));
    expect(find.text('Closeness 7 and up'), findsOneWidget);
    expect(find.text('Cleo'), findsOneWidget);
    expect(find.text('Dan'), findsNothing);

    // Built just below the edge counts as found: bring it fully in.
    await tester.ensureVisible(find.byTooltip('Closeness filter'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Closeness filter'));
    await tester.pumpAndSettle();
    await tester.tap(
      find.descendant(of: find.byType(AlertDialog), matching: find.text('5')),
    );
    await tester.pumpAndSettle();
    expect(find.byType(AlertDialog), findsNothing);
    expect(find.text('Closeness 5 and up'), findsOneWidget);
    await scrollToInsight(tester, find.text('Dan'));
    expect(find.text('Dan'), findsOneWidget);
  });

  testWidgets('the People tab on a narrow phone', (tester) async {
    final world = await peopleWorld();
    await world.open(tester, size: const Size(320, 640));
    await openInsightsTab(tester, 'People');

    for (final title in [
      'Mood before and after',
      'Rhythm',
      'Who you see most',
      'Closer wishes',
      'Never logged',
    ]) {
      await scrollToInsight(tester, find.text(title));
    }
    // Overflow anywhere above would have failed the test.
  });

  testWidgets('habits: a mistake again this week, ratings by tag', (
    tester,
  ) async {
    final world = InsightsWorld(people: [testPerson('Ani')]);
    final interrupted = await world.tag(TagKind.mistake, 'interrupted');
    final deep = await world.tag(TagKind.interaction, 'deep talk');
    await world.talk(1, {'ani'}, tagIds: {interrupted});
    await world.talk(3, {'ani'}, tagIds: {interrupted});
    for (var day = 10; day < 15; day++) {
      await world.talk(day, {'ani'}, rating: 8, tagIds: {deep});
    }
    await world.open(tester, size: const Size(320, 640));
    await openInsightsTab(tester, 'Habits');

    expect(find.text('interrupted'), findsOneWidget);
    expect(find.text('Again this week'), findsOneWidget);
    expect(find.text('2 times'), findsOneWidget);
    expect(find.text('last noted yesterday'), findsOneWidget);
    expect(find.text('this week'), findsOneWidget);
    await scrollToInsight(tester, find.text('deep talk'));
    expect(find.text('5 ratings'), findsOneWidget);
  });

  testWidgets('habits with nothing noted yet', (tester) async {
    final world = InsightsWorld(people: [testPerson('Ani')]);
    await world.talk(1, {'ani'});
    await world.open(tester);
    await openInsightsTab(tester, 'Habits');

    expect(find.text('None noted. Nice.'), findsOneWidget);
    expect(find.text('Ratings by tag'), findsOneWidget);
    expect(find.byIcon(Icons.lock_outline), findsOneWidget);
  });
}
