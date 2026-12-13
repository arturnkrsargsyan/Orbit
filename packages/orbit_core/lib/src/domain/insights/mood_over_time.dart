import 'package:orbit_core/src/domain/core/value_objects/local_date.dart';
import 'package:orbit_core/src/domain/insights/insight.dart';
import 'package:orbit_core/src/domain/insights/insight_thresholds.dart';
import 'package:orbit_core/src/domain/insights/rating_trend.dart';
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

/// How long one point of the mood chart covers.
enum MoodStep { day, week, month }

/// Mood over time: an average per day, week (weeks start on Monday) and
/// month; this week against last; and the chart's points per range.
final class MoodOverTime {
  MoodOverTime._(
    this.days,
    this.weeks,
    this.months,
    this.weekComparison,
    this._today,
  );

  /// A line needs two points; a range with fewer can't be picked.
  static const int minToDraw = 2;

  /// Shown first when it can be drawn: long enough for a trend, short
  /// enough to be about now (Stage 09 answers).
  static const TrendRange preferredRange = TrendRange.threeMonths;

  factory MoodOverTime.of(List<MoodEntry> moods, {required LocalDate today}) {
    final byDay = <LocalDate, List<MoodEntry>>{};
    final byWeek = <LocalDate, List<MoodEntry>>{};
    final byMonth = <LocalDate, List<MoodEntry>>{};
    // Oldest first, whatever order they came in: the maps keep it.
    final sorted = [...moods]..sort((a, b) => a.moment.compareTo(b.moment));
    for (final mood in sorted) {
      final date = mood.moment.date;
      (byDay[date] ??= []).add(mood);
      (byWeek[date.startOfWeek] ??= []).add(mood);
      (byMonth[_monthOf(date)] ??= []).add(mood);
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
      Map.fromEntries(byMonth.entries.map(average)),
      Insight.of(
        count: fewer,
        minCount: InsightThresholds.weekCompareMin,
        compute: () => WeekComparison(thisWeek: thisWeek!, lastWeek: lastWeek!),
      ),
      today,
    );
  }

  static LocalDate _monthOf(LocalDate date) =>
      LocalDate(date.year, date.month, 1);

  final LocalDate _today;

  /// By local day, oldest first.
  final Map<LocalDate, MoodAverage> days;

  /// By the Monday of each week, oldest first.
  final Map<LocalDate, MoodAverage> weeks;

  /// By the first day of each month, oldest first.
  final Map<LocalDate, MoodAverage> months;

  /// Counted by the week with fewer moods: both need enough.
  final Insight<WeekComparison> weekComparison;

  /// Days for a week or a month, weeks for 3 months, months beyond: about
  /// a dozen points or more, never hundreds.
  static MoodStep stepOf(TrendRange range) => switch (range) {
    TrendRange.week || TrendRange.month => MoodStep.day,
    TrendRange.threeMonths => MoodStep.week,
    TrendRange.year || TrendRange.all => MoodStep.month,
  };

  /// The first day [range] covers, today included; null for all time.
  LocalDate? startOf(TrendRange range) {
    final days = range.days;
    return days == null ? null : _today.addDays(1 - days);
  }

  /// The chart's points for [range], oldest first: each the average of its
  /// day, week or month (see [stepOf]). A week or month that started
  /// before the range but reaches into it counts.
  List<(LocalDate, MoodAverage)> pointsIn(TrendRange range) {
    final start = startOf(range);
    final (buckets, from) = switch (stepOf(range)) {
      MoodStep.day => (days, start),
      MoodStep.week => (weeks, start?.startOfWeek),
      MoodStep.month => (months, start == null ? null : _monthOf(start)),
    };
    return [
      for (final MapEntry(:key, :value) in buckets.entries)
        if (from == null || !key.isBefore(from)) (key, value),
    ];
  }

  bool canShow(TrendRange range) => pointsIn(range).length >= minToDraw;

  /// [preferredRange] when it can be drawn, else the shortest that can;
  /// null when none can.
  TrendRange? get defaultRange {
    if (canShow(preferredRange)) return preferredRange;
    for (final range in TrendRange.values) {
      if (canShow(range)) return range;
    }
    return null;
  }

  /// The average of every mood inside [range].
  MoodAverage? averageIn(TrendRange range) {
    final start = startOf(range);
    return _averageOver(start, _today);
  }

  /// The average over the same length of time just before [range], to say
  /// "up from"; null for all time or without moods then.
  MoodAverage? previousAverageIn(TrendRange range) {
    final start = startOf(range);
    final days = range.days;
    if (start == null || days == null) return null;
    return _averageOver(start.addDays(-days), start.addDays(-1));
  }

  /// From [from] (null: the beginning) to [to], both included.
  MoodAverage? _averageOver(LocalDate? from, LocalDate to) {
    var sum = 0.0;
    var count = 0;
    for (final MapEntry(:key, :value) in days.entries) {
      if (from != null && key.isBefore(from)) continue;
      if (key.isAfter(to)) continue;
      sum += value.average * value.count;
      count += value.count;
    }
    return count == 0 ? null : MoodAverage(sum / count, count);
  }
}
