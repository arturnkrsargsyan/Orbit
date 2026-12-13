import 'package:orbit_core/src/domain/core/value_objects/local_date.dart';
import 'package:orbit_core/src/domain/core/value_objects/local_moment.dart';
import 'package:orbit_core/src/domain/insights/mood_over_time.dart';
import 'package:orbit_core/src/domain/interactions/interaction.dart';

/// The spans the trend chart can show (Stage 06 answers).
enum TrendRange {
  week(7),
  month(30),
  threeMonths(90),
  year(365),
  all(null);

  const TrendRange(this.days);

  /// How far back it reaches; null for all time.
  final int? days;
}

/// How interactions with someone have gone over time: their ratings, per
/// [TrendRange]. Plain calculation, so it can be tested without widgets.
final class RatingTrend {
  RatingTrend(Iterable<Interaction> interactions, {required this.now})
    : _rated = [
        for (final interaction in interactions)
          if (interaction.rating != null) interaction,
      ]..sort((a, b) => a.moment.compareTo(b.moment));

  final LocalMoment now;

  /// Oldest first, rated only.
  final List<Interaction> _rated;

  /// A line needs two points; a range with fewer can't be picked.
  static const int minToDraw = 2;

  /// The range shown first is the shortest with at least this many
  /// ratings: enough to say "lately" without a single visit deciding it.
  static const int minForDefault = 3;

  bool get isEmpty => _rated.isEmpty;

  int get ratedCount => _rated.length;

  /// Rated interactions inside [range], oldest first.
  List<Interaction> ratedIn(TrendRange range) {
    final days = range.days;
    if (days == null) return _rated;
    final since = now.utc.subtract(Duration(days: days));
    return [
      for (final interaction in _rated)
        if (!interaction.moment.utc.isBefore(since)) interaction,
    ];
  }

  bool canShow(TrendRange range) => ratedIn(range).length >= minToDraw;

  /// The shortest range with [minForDefault] ratings, else all time.
  TrendRange get defaultRange => TrendRange.values.firstWhere(
    (range) => ratedIn(range).length >= minForDefault,
    orElse: () => TrendRange.all,
  );

  /// The average rating inside [range], or null without ratings.
  double? average(TrendRange range) => _averageOf(ratedIn(range));

  /// The average over the same length of time just before [range], to say
  /// "up from" or "down from". Null for all time or without ratings then.
  double? previousAverage(TrendRange range) {
    final days = range.days;
    if (days == null) return null;
    final end = now.utc.subtract(Duration(days: days));
    final start = end.subtract(Duration(days: days));
    return _averageOf([
      for (final interaction in _rated)
        if (!interaction.moment.utc.isBefore(start) &&
            interaction.moment.utc.isBefore(end))
          interaction,
    ]);
  }

  /// The chart's points for [range], oldest first, stepped like mood over
  /// time ([MoodOverTime.stepOf]): each the average rating of its day,
  /// week or month, so the person page draws the same chart as Insights.
  List<(LocalDate, MoodAverage)> pointsIn(TrendRange range) {
    final step = MoodOverTime.stepOf(range);
    final buckets = <LocalDate, List<int>>{};
    for (final interaction in ratedIn(range)) {
      final date = interaction.moment.date;
      final key = switch (step) {
        MoodStep.day => date,
        MoodStep.week => date.startOfWeek,
        MoodStep.month => LocalDate(date.year, date.month, 1),
      };
      (buckets[key] ??= []).add(interaction.rating!.value);
    }
    return [
      for (final MapEntry(:key, :value) in buckets.entries)
        (key, MoodAverage(_mean(value), value.length)),
    ];
  }

  static double? _averageOf(List<Interaction> interactions) =>
      interactions.isEmpty
      ? null
      : _mean([for (final i in interactions) i.rating!.value]);

  static double _mean(List<int> values) =>
      values.reduce((a, b) => a + b) / values.length;
}
