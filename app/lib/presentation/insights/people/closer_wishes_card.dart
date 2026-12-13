import 'package:material_ui/material_ui.dart';
import 'package:orbit/presentation/core/extensions/context_x.dart';
import 'package:orbit/presentation/core/theme/theme.dart';
import 'package:orbit/presentation/insights/utils/insight_colors.dart';
import 'package:orbit/presentation/insights/utils/insight_texts.dart';
import 'package:orbit/presentation/insights/visuals/segment_bar.dart';
import 'package:orbit/presentation/insights/widgets/insight_card.dart';
import 'package:orbit/presentation/insights/widgets/person_link.dart';
import 'package:orbit_core/orbit_core.dart';

/// Wish against reality: closeness now as a bar, the closeness you'd like
/// as a mark, and how often you've met lately (Stage 08 answers, 9e).
class CloserWishesCard extends StatelessWidget {
  const CloserWishesCard({required this.wishes, super.key});

  final List<CloserWish> wishes;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final secondary = context.text.bodySmall?.copyWith(
      color: colors.textSecondary,
    );
    return InsightCard(
      title: 'Closer wishes',
      meta: 'closeness now → wish',
      children: [
        for (final wish in wishes)
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              PersonLink(
                person: wish.person,
                trailing: _SeenChip(frequency: wish.frequency),
              ),
              SegmentBar(
                segments: [
                  (
                    share: wish.person.closeness.value / Score.max,
                    color: colors.accent,
                  ),
                ],
                markers: [wish.person.desiredCloseness!.value / Score.max],
              ),
              Row(
                children: [
                  Expanded(
                    child: Text(
                      'now ${wish.person.closeness.value}',
                      style: secondary,
                    ),
                  ),
                  Text(
                    'wish ${wish.person.desiredCloseness!.value}',
                    style: secondary?.copyWith(color: colors.textPrimary),
                  ),
                ],
              ),
            ],
          ),
      ],
    );
  }
}

/// "2× in 60 days", red when that's less than usual.
class _SeenChip extends StatelessWidget {
  const _SeenChip({required this.frequency});

  final PersonFrequency frequency;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final less = frequency.isLessThanUsual ?? false;
    final tone = less ? InsightColors.bad(colors) : colors.textSecondary;
    final usual = frequency.usualPerPeriod;
    return Tooltip(
      message: usual == null
          ? 'Seen ${InsightTexts.count(frequency.recent, 'time')} in '
                '${frequency.period} days'
          : 'Usually about ${usual.round()} in ${frequency.period} days',
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: InsightColors.wash(tone),
          borderRadius: OrbitRadii.pillAll,
        ),
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: OrbitSpacing.sm,
            vertical: OrbitSpacing.xxs,
          ),
          child: Text(
            '${frequency.recent}× in ${frequency.period} days',
            style: context.text.labelMedium?.copyWith(
              color: colors.textPrimary,
            ),
          ),
        ),
      ),
    );
  }
}
