import 'package:material_ui/material_ui.dart';
import 'package:orbit/presentation/insights/utils/insight_texts.dart';
import 'package:orbit/presentation/insights/visuals/score_dumbbell.dart';
import 'package:orbit/presentation/insights/widgets/change_chip.dart';
import 'package:orbit/presentation/insights/widgets/insight_card.dart';
import 'package:orbit_core/orbit_core.dart';

/// This week so far against last week: the two averages on the 1–10 scale,
/// joined, and the change as a chip (9e).
class WeekComparisonCard extends StatelessWidget {
  const WeekComparisonCard({required this.comparison, super.key});

  final WeekComparison comparison;

  @override
  Widget build(BuildContext context) {
    final last = comparison.lastWeek;
    final now = comparison.thisWeek;
    return InsightCard(
      title: 'This week vs last',
      trailing: [ChangeChip(change: comparison.change)],
      basis:
          '${InsightTexts.basis(now.count, noun: 'mood')} this week and '
          '${last.count} last week',
      children: [
        ScoreDumbbell(
          from: last.average,
          to: now.average,
          fromLabel: 'last ${InsightTexts.number(last.average)}',
          toLabel: 'this ${InsightTexts.number(now.average)}',
        ),
      ],
    );
  }
}
