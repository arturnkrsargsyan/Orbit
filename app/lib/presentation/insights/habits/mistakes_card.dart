import 'package:material_ui/material_ui.dart';
import 'package:orbit/presentation/core/extensions/context_x.dart';
import 'package:orbit/presentation/core/theme/theme.dart';
import 'package:orbit/presentation/insights/utils/insight_colors.dart';
import 'package:orbit/presentation/insights/utils/insight_texts.dart';
import 'package:orbit/presentation/insights/visuals/week_strip.dart';
import 'package:orbit/presentation/insights/widgets/insight_card.dart';
import 'package:orbit_core/orbit_core.dart';

/// Mistakes you noted in the last 90 days, most frequent first. Each has a
/// count coloured by how often (further down the mood scale is more), a square
/// per week for the last 12, and "again this week" or "recurring" (Stage 08
/// answers, 9e).
class MistakesCard extends StatelessWidget {
  const MistakesCard({required this.mistakes, required this.today, super.key});

  final List<MistakeStat> mistakes;
  final LocalDate today;

  @override
  Widget build(BuildContext context) {
    return InsightCard(
      title: 'Mistakes',
      meta: 'last ${InsightThresholds.mistakeRankDays} days',
      children: [
        if (mistakes.isEmpty)
          Text('None noted. Nice.', style: context.text.bodyMedium)
        else
          for (final (i, stat) in mistakes.indexed) ...[
            if (i > 0) const Divider(height: 1),
            _MistakeRow(stat: stat, today: today),
          ],
      ],
    );
  }
}

class _MistakeRow extends StatelessWidget {
  const _MistakeRow({required this.stat, required this.today});

  final MistakeStat stat;
  final LocalDate today;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final tone = InsightColors.often(colors, stat.count);
    final secondary = context.text.bodySmall?.copyWith(
      color: colors.textSecondary,
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(stat.tag.label, style: context.text.titleSmall),
            ),
            _Pill(label: InsightTexts.count(stat.count, 'time'), color: tone),
          ],
        ),
        const SizedBox(height: OrbitSpacing.sm),
        if (stat.weekly.isNotEmpty) ...[
          WeekStrip(counts: stat.weekly, color: tone),
          Row(
            children: [
              Expanded(
                child: Text(
                  '${InsightThresholds.mistakeStripWeeks} weeks ago',
                  style: secondary,
                ),
              ),
              Text('this week', style: secondary),
            ],
          ),
          const SizedBox(height: OrbitSpacing.xs),
        ],
        Wrap(
          spacing: OrbitSpacing.sm,
          runSpacing: OrbitSpacing.xs,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            if (stat.againThisWeek)
              _Pill(label: 'Again this week', color: InsightColors.bad(colors))
            else if (stat.isRecurring)
              _Pill(label: 'Recurring', color: tone),
            Text(_line(stat), style: secondary),
          ],
        ),
      ],
    );
  }

  /// "2 weeks without · rarer lately".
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
    return '$since$trend';
  }
}

/// A soft pill in [color], its text readable on it.
class _Pill extends StatelessWidget {
  const _Pill({required this.label, required this.color});

  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        color: InsightColors.wash(color),
        borderRadius: OrbitRadii.pillAll,
        border: Border.all(color: color),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: OrbitSpacing.sm,
          vertical: OrbitSpacing.xxs,
        ),
        child: Text(
          label,
          style: context.text.labelMedium?.copyWith(
            color: context.colors.textPrimary,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
    );
  }
}
