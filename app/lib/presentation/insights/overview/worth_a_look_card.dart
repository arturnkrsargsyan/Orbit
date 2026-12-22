import 'package:material_ui/material_ui.dart';
import 'package:orbit/presentation/core/extensions/context_x.dart';
import 'package:orbit/presentation/core/theme/theme.dart';
import 'package:orbit/presentation/insights/utils/insight_colors.dart';
import 'package:orbit/presentation/insights/utils/insight_texts.dart';
import 'package:orbit/presentation/insights/widgets/insight_card.dart';
import 'package:orbit_core/orbit_core.dart';

/// Mistakes noted again this week. People to act on have their own card,
/// Reach out (vault: D057).
class WorthALookCard extends StatelessWidget {
  const WorthALookCard({required this.mistakes, super.key});

  final List<MistakeStat> mistakes;

  @override
  Widget build(BuildContext context) {
    return InsightCard(
      title: 'Worth a look',
      children: [for (final stat in mistakes) _MistakeItem(stat: stat)],
    );
  }
}

class _MistakeItem extends StatelessWidget {
  const _MistakeItem({required this.stat});

  final MistakeStat stat;

  @override
  Widget build(BuildContext context) {
    final tone = InsightColors.often(context.colors, stat.recentCount);
    return Row(
      children: [
        Icon(Icons.replay, color: tone),
        const SizedBox(width: OrbitSpacing.sm),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(stat.tag.label, style: context.text.titleSmall),
              Text(
                'again this week · '
                '${InsightTexts.count(stat.recentCount, 'time')} in '
                '${InsightThresholds.mistakeRecurringDays} days',
                style: context.text.bodySmall?.copyWith(
                  color: context.colors.textSecondary,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
