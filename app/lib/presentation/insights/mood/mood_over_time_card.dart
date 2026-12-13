import 'package:material_ui/material_ui.dart';
import 'package:orbit/presentation/core/extensions/context_x.dart';
import 'package:orbit/presentation/core/theme/theme.dart';
import 'package:orbit/presentation/core/ui/charts/score_line_chart.dart';
import 'package:orbit/presentation/core/utils/date_labels.dart';
import 'package:orbit/presentation/insights/utils/insight_texts.dart';
import 'package:orbit/presentation/insights/utils/locked_insight.dart';
import 'package:orbit/presentation/insights/widgets/insight_card.dart';
import 'package:orbit/presentation/insights/widgets/locked_insight_row.dart';
import 'package:orbit/presentation/people/utils/insight_labels.dart';
import 'package:orbit_core/orbit_core.dart';

/// Your mood as a line, with the same ranges as a person's rating trend;
/// 3 months first (Stage 09 answers).
///
/// Stateful only for the picked range, which belongs to this visit.
class MoodOverTimeCard extends StatefulWidget {
  const MoodOverTimeCard({
    required this.moodOverTime,
    required this.today,
    super.key,
  });

  final MoodOverTime moodOverTime;
  final LocalDate today;

  @override
  State<MoodOverTimeCard> createState() => _MoodOverTimeCardState();
}

class _MoodOverTimeCardState extends State<MoodOverTimeCard> {
  TrendRange? _picked;

  /// Below this, a change reads as "about the same": half a point either
  /// way is within the noise of a 1–10 scale.
  static const double _sameWithin = 0.5;

  @override
  Widget build(BuildContext context) {
    final mood = widget.moodOverTime;
    final today = widget.today;
    final fallback = mood.defaultRange;
    if (fallback == null) {
      return const LockedInsightRow(
        locked: LockedInsight(
          title: 'Mood over time',
          needs: 'Needs moods on ${MoodOverTime.minToDraw} different days',
        ),
      );
    }
    // A picked range can run out of points as days pass; then the default
    // takes over again.
    final picked = _picked;
    final range = picked != null && mood.canShow(picked) ? picked : fallback;
    final points = mood.pointsIn(range);
    final step = MoodOverTime.stepOf(range);
    final start = mood.startOf(range) ?? points.first.$1;
    final average = mood.averageIn(range)!;
    final summary = _summary(range, average, mood.previousAverageIn(range));

    return InsightCard(
      title: 'Mood over time',
      basis: InsightTexts.basis(average.count, noun: 'mood'),
      children: [
        Wrap(
          spacing: OrbitSpacing.xs,
          runSpacing: OrbitSpacing.xs,
          children: [
            for (final option in TrendRange.values)
              ChoiceChip(
                label: Text(InsightLabels.rangeChip(option)),
                selected: option == range,
                onSelected: mood.canShow(option)
                    ? (_) => setState(() => _picked = option)
                    : null,
              ),
          ],
        ),
        Text(summary, style: context.text.bodyMedium),
        ScoreLineChart(
          line: [
            for (final (date, value) in points)
              ScorePoint(
                start.daysUntil(date).toDouble(),
                value.average,
                '${InsightTexts.number(value.average)} · '
                '${_pointLabel(date, step, today)} '
                '(${InsightTexts.count(value.count, 'mood')})',
              ),
          ],
          minX: points.first.$1.isBefore(start)
              ? start.daysUntil(points.first.$1).toDouble()
              : 0,
          maxX: start.daysUntil(today).toDouble(),
          startLabel: DateLabels.shortDay(start, today),
          endLabel: 'Today',
          semanticsLabel: summary,
        ),
      ],
    );
  }

  static String _summary(
    TrendRange range,
    MoodAverage average,
    MoodAverage? previous,
  ) {
    final head =
        '${InsightLabels.rangeName(range)}: '
        '${InsightTexts.number(average.average)} on average';
    if (previous == null) return head;
    final change = average.average - previous.average;
    if (change.abs() < _sameWithin) return '$head, about the same as before';
    return '$head, ${change > 0 ? 'up' : 'down'} from '
        '${InsightTexts.number(previous.average)}';
  }

  /// "Sat 12 Dec", "Week of 7 Dec", "December 2026".
  static String _pointLabel(
    LocalDate date,
    MoodStep step,
    LocalDate today,
  ) => switch (step) {
    MoodStep.day => DateLabels.shortDay(date, today),
    MoodStep.week =>
      'Week of ${date.day} ${DateLabels.months[date.month - 1].substring(0, 3)}',
    MoodStep.month => DateLabels.monthYear(date.year, date.month),
  };
}
