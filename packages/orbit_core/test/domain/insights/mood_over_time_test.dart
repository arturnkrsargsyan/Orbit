import 'package:orbit_core/orbit_core.dart';
import 'package:test/test.dart';

import 'fixtures.dart';

void main() {
  test('averages per day and per week, weeks from Monday', () {
    final result = MoodOverTime.of([
      mood(today, 8),
      mood(today, 6, hour: 18),
      mood(daysAgo(5), 4), // Monday 7 December
      mood(daysAgo(6), 2), // Sunday 6 December: last week
    ], today: today);

    expect(result.days[today]!.average, 7);
    expect(result.days[today]!.count, 2);
    expect(result.weeks.keys, [
      LocalDate(2026, 11, 30),
      LocalDate(2026, 12, 7),
    ]);
    expect(result.weeks[LocalDate(2026, 12, 7)]!.average, 6);
  });

  test('this week against last needs 3 moods in each', () {
    final lastWeek = [for (var d = 6; d <= 8; d++) mood(daysAgo(d), 4)];
    final thisWeek = [mood(daysAgo(1), 6), mood(daysAgo(2), 7)];

    final locked = MoodOverTime.of([...lastWeek, ...thisWeek], today: today);
    expect(locked.weekComparison.isLocked, isTrue);
    expect(locked.weekComparison.remaining, 1);

    final shown = MoodOverTime.of([
      ...lastWeek,
      ...thisWeek,
      mood(today, 8),
    ], today: today);
    expect(shown.weekComparison.value!.change, 3);
  });

  test('a mood belongs to the day where it was logged', () {
    // 23:30 UTC is 3:30 the next morning at UTC+4.
    final late = MoodEntry(
      id: 'late',
      moment: LocalMoment(
        utc: DateTime.utc(2026, 12, 11, 23, 30),
        offset: const Duration(hours: 4),
      ),
      score: Score(5),
    );
    final result = MoodOverTime.of([late], today: today);
    expect(result.days.keys.single, today);
    expect(MoodPatterns.of([late]).byDayPart.count, 1);
  });

  group('patterns', () {
    test('time slots by the local hour', () {
      expect(DayPart.ofHour(4), DayPart.night);
      expect(DayPart.ofHour(5), DayPart.morning);
      expect(DayPart.ofHour(12), DayPart.afternoon);
      expect(DayPart.ofHour(17), DayPart.evening);
      expect(DayPart.ofHour(22), DayPart.night);
    });

    test('locked until 14 days have moods; thin slots are left out', () {
      List<MoodEntry> days(int count) => [
        for (var d = 0; d < count; d++) ...[
          mood(daysAgo(d), 7, hour: 8),
          mood(daysAgo(d), 4, hour: 20),
        ],
      ];
      expect(MoodPatterns.of(days(13)).byDayPart.remaining, 1);

      final patterns = MoodPatterns.of([
        ...days(14),
        mood(today, 9, hour: 14),
        mood(daysAgo(1), 9, hour: 14),
      ]);
      final slots = patterns.byDayPart.value!;
      expect(slots.buckets.keys, {DayPart.morning, DayPart.evening});
      expect(slots.best, DayPart.morning);
      expect(slots.worst, DayPart.evening);
      expect(patterns.byWeekday.value!.buckets, hasLength(7));
    });
  });
}
