import 'package:orbit/presentation/core/utils/date_labels.dart';
import 'package:orbit/presentation/insights/utils/insight_texts.dart';
import 'package:orbit_core/orbit_core.dart';

/// Words for the profile's "How it's going": trend summaries and the effect
/// on your mood. Describes what happened, never claims a cause.
abstract final class InsightLabels {
  /// Below this, a change reads as "about the same": half a point either
  /// way is within the noise of a 1–10 scale.
  static const double _sameWithin = 0.5;

  /// A chart point's day, week or month: "Sat 12 Dec", "Week of 7 Dec",
  /// "December 2026". Mood over time and the rating chart share it.
  static String pointLabel(LocalDate date, MoodStep step, LocalDate today) =>
      switch (step) {
        MoodStep.day => DateLabels.shortDay(date, today),
        MoodStep.week =>
          'Week of ${date.day} '
              '${DateLabels.months[date.month - 1].substring(0, 3)}',
        MoodStep.month => DateLabels.monthYear(date.year, date.month),
      };

  static String rangeChip(TrendRange range) => switch (range) {
    TrendRange.week => 'Week',
    TrendRange.month => 'Month',
    TrendRange.threeMonths => '3 months',
    TrendRange.year => 'Year',
    TrendRange.all => 'All',
  };

  /// "Last 3 months", "All time".
  static String rangeName(TrendRange range) => switch (range) {
    TrendRange.week => 'Last week',
    TrendRange.month => 'Last month',
    TrendRange.threeMonths => 'Last 3 months',
    TrendRange.year => 'Last year',
    TrendRange.all => 'All time',
  };

  /// "Last month: 7.2 on average, up from 6.1". Without an earlier period
  /// to compare, how many ratings it is based on instead.
  static String trendSummary(RatingTrend trend, TrendRange range) {
    final average = trend.average(range);
    if (average == null) return 'No ratings in this time';
    final head = '${rangeName(range)}: ${number(average)} on average';
    final previous = trend.previousAverage(range);
    if (previous == null) {
      final count = trend.ratedIn(range).length;
      return '$head · $count ${count == 1 ? 'rating' : 'ratings'}';
    }
    final change = average - previous;
    if (change.abs() < _sameWithin) return '$head, about the same as before';
    return '$head, ${change > 0 ? 'up' : 'down'} from ${number(previous)}';
  }

  /// Shown instead of the chart until there is something to draw.
  static String trendNotYet(int rated) =>
      'Rate a few interactions to see a trend ($rated rated so far).';

  /// "Your mood is 1.2 higher after time with Ani (5.4 → 6.6)", with
  /// "Early sign:" while the count is small (Stage 06 answers).
  static String effect(
    MoodEffect effect,
    String name, {
    required bool earlySign,
  }) {
    final change = effect.change;
    final sentence = change.abs() < _sameWithin
        ? 'Your mood is about the same before and after time with $name'
        : 'Your mood is ${number(change.abs())} '
              '${change > 0 ? 'higher' : 'lower'} after time with $name';
    final numbers =
        '(${number(effect.averageBefore)} → ${number(effect.averageAfter)})';
    return '${earlySign ? 'Early sign: ' : ''}$sentence $numbers';
  }

  /// "All time · based on 6 interactions · 4 in a group" (Stage 08
  /// answers: group interactions count fully, and say so).
  static String effectBasis(MoodEffect effect) => [
    'All time',
    'based on ${InsightTexts.count(effect.count, 'interaction')}',
    if (effect.groupCount > 0) '${effect.groupCount} in a group',
    ?InsightTexts.usualShare(effect),
  ].join(' · ');

  static String effectNotYet(int count) =>
      'Shows once ${MoodEffect.minCount} interactions have '
      '${InsightTexts.effectNeeds} ($count so far).';

  /// One decimal, the way averages read naturally: "7.2", "6.0".
  static String number(double value) => value.toStringAsFixed(1);
}
