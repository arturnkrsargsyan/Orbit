import 'package:orbit_core/src/domain/core/value_objects/local_date.dart';
import 'package:orbit_core/src/domain/insights/insight.dart';
import 'package:orbit_core/src/domain/insights/insight_thresholds.dart';
import 'package:orbit_core/src/domain/moods/mood_entry.dart';

/// The average mood of one stretch of time (a day, a week, a time slot).
final class MoodAverage {
  const MoodAverage(this.average, this.count);

  static MoodAverage? of(Iterable<MoodEntry> moods) {
    var sum = 0;
    var count = 0;
    for (final mood in moods) {
      sum += mood.score.value;
      count++;
    }
    return count == 0 ? null : MoodAverage(sum / count, count);
  }

  final double average;

  /// Moods it's based on.
  final int count;

  @override
  String toString() => '${average.toStringAsFixed(1)} ($count)';
}

/// This week so far against last week.
final class WeekComparison {
  const WeekComparison({required this.thisWeek, required this.lastWeek});

  final MoodAverage thisWeek;
  final MoodAverage lastWeek;

  /// Positive: better this week.
  double get change => thisWeek.average - lastWeek.average;
}

/// Mood over time: an average per day and per week (weeks start on
/// Monday), and this week against last.
final class MoodOverTime {
  MoodOverTime._(this.days, this.weeks, this.weekComparison);

  factory MoodOverTime.of(List<MoodEntry> moods, {required LocalDate today}) {
    final byDay = <LocalDate, List<MoodEntry>>{};
    final byWeek = <LocalDate, List<MoodEntry>>{};
    // Oldest first, whatever order they came in: the maps keep it.
    final sorted = [...moods]..sort((a, b) => a.moment.compareTo(b.moment));
    for (final mood in sorted) {
      final date = mood.moment.date;
      (byDay[date] ??= []).add(mood);
      (byWeek[date.startOfWeek] ??= []).add(mood);
    }
    MapEntry<LocalDate, MoodAverage> average(
      MapEntry<LocalDate, List<MoodEntry>> entry,
    ) => MapEntry(entry.key, MoodAverage.of(entry.value)!);

    final thisWeek = MoodAverage.of(byWeek[today.startOfWeek] ?? const []);
    final lastWeek = MoodAverage.of(
      byWeek[today.startOfWeek.addDays(-7)] ?? const [],
    );
    final fewer = [
      thisWeek?.count ?? 0,
      lastWeek?.count ?? 0,
    ].reduce((a, b) => a < b ? a : b);
    return MoodOverTime._(
      Map.fromEntries(byDay.entries.map(average)),
      Map.fromEntries(byWeek.entries.map(average)),
      Insight.of(
        count: fewer,
        minCount: InsightThresholds.weekCompareMin,
        compute: () => WeekComparison(thisWeek: thisWeek!, lastWeek: lastWeek!),
      ),
    );
  }

  /// By local day, oldest first.
  final Map<LocalDate, MoodAverage> days;

  /// By the Monday of each week, oldest first.
  final Map<LocalDate, MoodAverage> weeks;

  /// Counted by the week with fewer moods: both need enough.
  final Insight<WeekComparison> weekComparison;
}
