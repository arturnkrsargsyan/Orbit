import 'package:material_ui/material_ui.dart';
import 'package:orbit/presentation/core/ui/charts/score_line_chart.dart';
import 'package:orbit/presentation/core/utils/date_labels.dart';
import 'package:orbit_core/orbit_core.dart';

/// Ratings over time: a dot per rating in its mood colour, and a calm line
/// through the running average (Stage 06 answers). Tap a dot for its date.
class RatingChart extends StatelessWidget {
  const RatingChart({
    required this.ratings,
    required this.smoothed,
    required this.from,
    required this.to,
    required this.today,
    required this.semanticsLabel,
    super.key,
  });

  /// Oldest first.
  final List<(LocalMoment moment, Score score)> ratings;

  /// One value per rating: the line's height at that rating.
  final List<double> smoothed;

  /// The time the chart spans, left to right.
  final DateTime from;
  final DateTime to;
  final LocalDate today;

  /// What the chart says, for screen readers.
  final String semanticsLabel;

  /// Hours along the span: fine enough for two ratings on one day.
  double _x(DateTime utc) =>
      utc.difference(from).inMinutes / Duration.minutesPerHour;

  @override
  Widget build(BuildContext context) {
    final fromDay = LocalMoment(
      utc: from,
      offset: ratings.first.$1.offset,
    ).date;
    return ScoreLineChart(
      line: [
        for (final (i, (moment, _)) in ratings.indexed)
          ScorePoint(_x(moment.utc), smoothed[i], ''),
      ],
      lineDots: false,
      dots: [
        for (final (moment, score) in ratings)
          ScorePoint(
            _x(moment.utc),
            score.value.toDouble(),
            '${score.value} · ${DateLabels.shortDay(moment.date, today)}',
          ),
      ],
      minX: 0,
      maxX: _x(to),
      startLabel: DateLabels.shortDay(fromDay, today),
      endLabel: 'Today',
      semanticsLabel: semanticsLabel,
    );
  }
}
