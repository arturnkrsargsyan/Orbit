import 'package:orbit_core/orbit_core.dart';
import 'package:test/test.dart';

import 'fixtures.dart';

void main() {
  test('last week is Monday to Sunday; the last 7 days end today', () {
    final week = DateSpan.lastWeek(today);
    expect(
      (week.start, week.end),
      (LocalDate(2026, 11, 30), LocalDate(2026, 12, 6)),
    );
    final seven = DateSpan.last7Days(today);
    expect((seven.start, seven.end), (LocalDate(2026, 12, 6), today));
    expect(seven.previous.end, LocalDate(2026, 12, 5));
  });

  test('needs 3 moods or an interaction', () {
    Insight<WeeklySummary> summary(InsightData data) => WeeklySummary.of(
      data,
      DateSpan.last7Days(today),
      offset: Duration.zero,
    );
    final twoMoods = InsightData(
      moods: [mood(today, 5), mood(daysAgo(1), 6)],
      interactions: const [],
      people: const [],
      plans: const [],
    );
    expect(summary(twoMoods).isLocked, isTrue);

    final oneTalk = InsightData(
      moods: const [],
      interactions: [
        talk(today, {'ben'}),
      ],
      people: const [],
      plans: const [],
    );
    expect(summary(oneTalk).value!.interactionCount, 1);
  });

  test('the week in numbers', () {
    final interrupted = tag('interrupted', TagKind.mistake);
    final data = InsightData(
      moods: [
        mood(daysAgo(1), 8),
        mood(daysAgo(2), 4),
        mood(daysAgo(2), 6),
        mood(daysAgo(10), 3), // the 7 days before
      ],
      interactions: [
        talk(daysAgo(1), {'ani', 'ben'}, rating: 9),
        talk(daysAgo(3), {'ani'}, rating: 5, tags: [interrupted]),
        talk(daysAgo(4), {'cleo'}, tags: [interrupted]),
        talk(daysAgo(20), {'ben'}),
      ],
      people: const [],
      plans: [
        plan({'ani'}, PlanStatus.done, endedAt: DateTime.utc(2026, 12, 10)),
        plan({'ani'}, PlanStatus.done, endedAt: DateTime.utc(2026, 11, 1)),
        plan(
          {'ani'},
          PlanStatus.didntHappen,
          endedAt: DateTime.utc(2026, 12, 10),
        ),
      ],
    );

    final summary = WeeklySummary.of(
      data,
      DateSpan.last7Days(today),
      offset: Duration.zero,
    ).value!;
    expect(summary.mood!.average, 6);
    expect(summary.previousMood!.average, 3);
    expect(summary.bestDay, daysAgo(1));
    expect(summary.worstDay, daysAgo(2));
    expect(summary.interactionCount, 3);
    expect(summary.peopleSeen, {'ani', 'ben', 'cleo'});
    expect(summary.mostSeen, {'ani'});
    expect(summary.bestInteraction!.rating!.value, 9);
    expect(summary.mistakeCount, 2);
    expect(summary.topMistake, interrupted);
    expect(summary.plansDone, 1);
    // 6 to 12 Dec before: 29 Nov to 5 Dec holds none of the talks.
    expect(summary.previousInteractionCount, 0);
    expect(summary.previousPeopleSeen, 0);
  });

  test('saw most: everyone tied at the top, nobody when all once', () {
    WeeklySummary week(List<Interaction> interactions) => WeeklySummary.of(
      InsightData(
        moods: const [],
        interactions: interactions,
        people: const [],
        plans: const [],
      ),
      DateSpan.last7Days(today),
      offset: Duration.zero,
    ).value!;

    expect(
      week([
        talk(daysAgo(1), {'ani', 'ben'}),
        talk(daysAgo(2), {'ani', 'ben', 'cleo'}),
      ]).mostSeen,
      {'ani', 'ben'},
    );
    expect(
      week([
        talk(daysAgo(1), {'ani', 'ben'}),
      ]).mostSeen,
      isEmpty,
    );
    expect(
      week([
        talk(daysAgo(1), {'ani'}),
      ]).mostSeen,
      {'ani'},
    );
  });
}
