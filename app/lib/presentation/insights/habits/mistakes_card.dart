import 'package:material_ui/material_ui.dart';
import 'package:orbit/presentation/core/extensions/context_x.dart';
import 'package:orbit/presentation/core/theme/theme.dart';
import 'package:orbit/presentation/insights/utils/insight_texts.dart';
import 'package:orbit/presentation/insights/widgets/insight_card.dart';
import 'package:orbit_core/orbit_core.dart';

/// Mistakes you noted in the last 90 days, most frequent first: recurring
/// at twice in 30 days, "again this week" at twice within a week, weeks
/// without, and whether it's getting rarer (Stage 08 answers).
class MistakesCard extends StatelessWidget {
  const MistakesCard({required this.mistakes, required this.today, super.key});

  final List<MistakeStat> mistakes;
  final LocalDate today;

  @override
  Widget build(BuildContext context) {
    final secondary = context.text.bodySmall?.copyWith(
      color: context.colors.textSecondary,
    );
    return InsightCard(
      title: 'Mistakes',
      subtitle: 'Noted in the last ${InsightThresholds.mistakeRankDays} days',
      children: [
        if (mistakes.isEmpty)
          Text('None noted. Nice.', style: context.text.bodyMedium)
        else
          for (final stat in mistakes)
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Wrap(
                  spacing: OrbitSpacing.sm,
                  runSpacing: OrbitSpacing.xs,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Text(stat.tag.label, style: context.text.titleSmall),
                    if (stat.againThisWeek)
                      const _Badge('Again this week', strong: true)
                    else if (stat.isRecurring)
                      const _Badge('Recurring'),
                  ],
                ),
                Text(_line(stat), style: secondary),
              ],
            ),
      ],
    );
  }

  /// "3 times · 2 weeks without · rarer lately".
  String _line(MistakeStat stat) {
    final days = stat.lastNoted.daysUntil(today);
    final since = stat.weeksSinceLast > 0
        ? '${InsightTexts.count(stat.weeksSinceLast, 'week')} without'
        : 'last noted ${InsightTexts.ago(days)}';
    final trend = switch (stat.trend) {
      MistakeTrend.rarer => ' · rarer lately',
      MistakeTrend.moreOften => ' · more often lately',
      MistakeTrend.steady => ' · about as often as before',
      null => '',
    };
    return '${InsightTexts.count(stat.count, 'time')} · $since$trend';
  }
}

class _Badge extends StatelessWidget {
  const _Badge(this.label, {this.strong = false});

  final String label;

  /// Accent for "again this week"; quiet for plain recurring.
  final bool strong;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: strong ? colors.accentSoft : colors.surfaceMuted,
        borderRadius: OrbitRadii.pillAll,
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: OrbitSpacing.sm,
          vertical: OrbitSpacing.xxs,
        ),
        child: Text(
          label,
          style: context.text.labelSmall?.copyWith(
            color: strong ? colors.accent : colors.textSecondary,
          ),
        ),
      ),
    );
  }
}
