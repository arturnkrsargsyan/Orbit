import 'package:orbit_core/src/domain/core/value_objects/local_moment.dart';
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

  /// Each point of the line is the average of this many ratings up to it,
  /// so one bad day doesn't spike the line (Stage 06 answers).
  static const int smoothing = 3;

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

  /// The line through [range]: each point the average of up to
  /// [smoothing] ratings ending at it.
  List<double> smoothed(TrendRange range) {
    final ratings = [for (final i in ratedIn(range)) i.rating!.value];
    return [
      for (var i = 0; i < ratings.length; i++)
        _mean(
          ratings.sublist(i + 1 < smoothing ? 0 : i + 1 - smoothing, i + 1),
        ),
    ];
  }

  static double? _averageOf(List<Interaction> interactions) =>
      interactions.isEmpty
      ? null
      : _mean([for (final i in interactions) i.rating!.value]);

  static double _mean(List<int> values) =>
      values.reduce((a, b) => a + b) / values.length;
}
