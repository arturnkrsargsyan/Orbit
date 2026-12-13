import 'package:material_ui/material_ui.dart';
import 'package:orbit/presentation/core/extensions/context_x.dart';
import 'package:orbit/presentation/insights/utils/insight_texts.dart';
import 'package:orbit/presentation/insights/widgets/insight_card.dart';
import 'package:orbit_core/orbit_core.dart';

/// This week so far against last week.
class WeekComparisonCard extends StatelessWidget {
  const WeekComparisonCard({required this.comparison, super.key});

  final WeekComparison comparison;

  /// Within this of last week reads "about the same".
  static const double _sameWithin = 0.3;

  @override
  Widget build(BuildContext context) {
    final change = comparison.change;
    final now = InsightTexts.number(comparison.thisWeek.average);
    final before = InsightTexts.number(comparison.lastWeek.average);
    final sentence = change.abs() < _sameWithin
        ? 'This week so far: $now, about the same as last week ($before).'
        : 'This week so far: $now, ${change > 0 ? 'up' : 'down'} '
              '${InsightTexts.number(change.abs())} from last week ($before).';
    return InsightCard(
      title: 'This week against last',
      basis:
          '${InsightTexts.basis(comparison.thisWeek.count, noun: 'mood')} '
          'this week and ${comparison.lastWeek.count} last week',
      children: [Text(sentence, style: context.text.bodyLarge)],
    );
  }
}
