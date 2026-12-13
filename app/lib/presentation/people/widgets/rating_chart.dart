import 'package:material_ui/material_ui.dart';
import 'package:orbit/presentation/core/ui/charts/score_line_chart.dart';
import 'package:orbit/presentation/core/utils/date_labels.dart';
import 'package:orbit/presentation/insights/utils/insight_texts.dart';
import 'package:orbit/presentation/people/utils/insight_labels.dart';
import 'package:orbit_core/orbit_core.dart';

/// Ratings over time, drawn exactly like mood over time on Insights: a dot
/// per day, week or month in its mood colour, on a line with a soft wash.
/// Tap a dot for its average, date and how many ratings.
class RatingChart extends StatelessWidget {
  const RatingChart({
    required this.points,
    required this.range,
    required this.today,
    required this.semanticsLabel,
    super.key,
  });

  /// Oldest first: [RatingTrend.pointsIn].
  final List<(LocalDate, MoodAverage)> points;
  final TrendRange range;
  final LocalDate today;

  /// What the chart says, for screen readers.
  final String semanticsLabel;

  @override
  Widget build(BuildContext context) {
    final step = MoodOverTime.stepOf(range);
    final days = range.days;
    final start = days == null ? points.first.$1 : today.addDays(1 - days);
    return ScoreLineChart(
      line: [
        for (final (date, value) in points)
          ScorePoint(
            start.daysUntil(date).toDouble(),
            value.average,
            '${InsightTexts.number(value.average)} · '
            '${InsightLabels.pointLabel(date, step, today)} '
            '(${InsightTexts.count(value.count, 'rating')})',
          ),
      ],
      // A week or month that began before the range still counts.
      minX: points.first.$1.isBefore(start)
          ? start.daysUntil(points.first.$1).toDouble()
          : 0,
      maxX: start.daysUntil(today).toDouble(),
      startLabel: DateLabels.shortDay(start, today),
      endLabel: 'Today',
      semanticsLabel: semanticsLabel,
    );
  }
}
