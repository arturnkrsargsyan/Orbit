import 'package:orbit_core/src/domain/insights/insight.dart';
import 'package:orbit_core/src/domain/insights/insight_thresholds.dart';
import 'package:orbit_core/src/domain/insights/mood_over_time.dart';
import 'package:orbit_core/src/domain/moods/mood_entry.dart';

/// Parts of the day, by the local hour the mood was logged.
enum DayPart {
  /// 5:00–11:59.
  morning,

  /// 12:00–16:59.
  afternoon,

  /// 17:00–21:59.
  evening,

  /// 22:00–4:59.
  night;

  static DayPart ofHour(int hour) => switch (hour) {
    >= 5 && < 12 => morning,
    >= 12 && < 17 => afternoon,
    >= 17 && < 22 => evening,
    _ => night,
  };
}

/// Averages per group (a time slot, a weekday), only groups with enough
/// moods, with the best and the worst.
final class MoodBuckets<K> {
  MoodBuckets(Map<K, MoodAverage> all)
    : buckets = {
        for (final entry in all.entries)
          if (entry.value.count >= InsightThresholds.patternBucketMin)
            entry.key: entry.value,
      };

  final Map<K, MoodAverage> buckets;

  /// Null with fewer than two groups: nothing to compare.
  K? get best => _extreme((a, b) => a > b);
  K? get worst => _extreme((a, b) => a < b);

  K? _extreme(bool Function(double, double) wins) {
    if (buckets.length < 2) return null;
    return buckets.entries
        .reduce((a, b) => wins(b.value.average, a.value.average) ? b : a)
        .key;
  }
}

/// When your mood tends to be higher or lower: by time of day and by
/// weekday (Monday is 1). Locked until there are moods on enough days.
final class MoodPatterns {
  MoodPatterns._(this.byDayPart, this.byWeekday);

  factory MoodPatterns.of(List<MoodEntry> moods) {
    final days = {for (final mood in moods) mood.moment.date}.length;
    Map<K, MoodAverage> group<K>(K Function(MoodEntry) key) {
      final groups = <K, List<MoodEntry>>{};
      for (final mood in moods) {
        (groups[key(mood)] ??= []).add(mood);
      }
      return {
        for (final entry in groups.entries)
          entry.key: MoodAverage.of(entry.value)!,
      };
    }

    return MoodPatterns._(
      Insight.of(
        count: days,
        minCount: InsightThresholds.patternMinDays,
        compute: () =>
            MoodBuckets(group((m) => DayPart.ofHour(m.moment.wallTime.hour))),
      ),
      Insight.of(
        count: days,
        minCount: InsightThresholds.patternMinDays,
        compute: () => MoodBuckets(group((m) => m.moment.date.weekday)),
      ),
    );
  }

  /// Counted in days with moods.
  final Insight<MoodBuckets<DayPart>> byDayPart;
  final Insight<MoodBuckets<int>> byWeekday;
}
