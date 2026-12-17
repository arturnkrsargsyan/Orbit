import 'package:material_ui/material_ui.dart';
import 'package:orbit/presentation/core/extensions/context_x.dart';
import 'package:orbit/presentation/core/theme/theme.dart';
import 'package:orbit/presentation/insights/utils/insight_colors.dart';
import 'package:orbit/presentation/insights/utils/insight_texts.dart';
import 'package:orbit/presentation/insights/utils/worth_a_look.dart';
import 'package:orbit/presentation/insights/visuals/segment_bar.dart';
import 'package:orbit/presentation/insights/widgets/insight_card.dart';
import 'package:orbit/presentation/insights/widgets/legend_caption.dart';
import 'package:orbit/presentation/insights/widgets/person_link.dart';
import 'package:orbit/presentation/plans/widgets/plan_sheet.dart';
import 'package:orbit_core/orbit_core.dart';

/// What you might act on, each with a bar instead of a sentence: drifting
/// (usual gap against now), a closer wish fading (lately against usual),
/// a mistake again this week. People get *Plan something* (Stage 09).
class WorthALookCard extends StatelessWidget {
  const WorthALookCard({required this.items, required this.people, super.key});

  final List<WorthALook> items;
  final Map<String, Person> people;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return InsightCard(
      title: 'Worth a look',
      meta: '${items.length}',
      children: [
        for (final (i, item) in items.indexed) ...[
          if (i > 0) const Divider(height: 1),
          switch (item) {
            Drifting(:final personId, :final rhythm) => _PersonItem(
              person: people[personId],
              icon: Icons.trending_down,
              tone: InsightColors.bad(colors),
              tag: 'drifting',
              // Usual gap in grey, the time past it in the "worse" colour.
              bar: SegmentBar(
                segments: [
                  (
                    share: rhythm.usualGapDays / rhythm.daysSinceLast,
                    color: colors.textSecondary,
                  ),
                  (share: 1, color: InsightColors.bad(colors)),
                ],
              ),
              caption: [
                (
                  text: 'usually ~${InsightTexts.span(rhythm.usualGapDays)}',
                  color: colors.textSecondary,
                ),
                (
                  text:
                      '${InsightTexts.span(rhythm.daysSinceLast)} since you met',
                  color: InsightColors.bad(colors),
                ),
              ],
            ),
            WishFading(:final wish) => _wishItem(context, wish),
            MistakeAgain(:final stat) => _MistakeItem(stat: stat),
          },
        ],
      ],
    );
  }

  Widget _wishItem(BuildContext context, CloserWish wish) {
    final colors = context.colors;
    final f = wish.frequency;
    final usual = f.usualPerPeriod!;
    final scale = usual > f.recent ? usual : f.recent.toDouble();
    return _PersonItem(
      person: wish.person,
      icon: Icons.favorite_border,
      tone: colors.accent,
      tag: 'seeing less',
      // Lately against the usual (the marker).
      bar: SegmentBar(
        segments: [(share: f.recent / scale, color: colors.accent)],
        markers: [usual / scale],
      ),
      caption: [
        (text: 'met ${f.recent}× in ${f.period} days', color: colors.accent),
        (text: 'usually about ${usual.round()}', color: colors.textPrimary),
      ],
    );
  }
}

class _PersonItem extends StatelessWidget {
  const _PersonItem({
    required this.person,
    required this.icon,
    required this.tone,
    required this.tag,
    required this.bar,
    required this.caption,
  });

  /// Null only if the person went missing between snapshot and build.
  final Person? person;
  final IconData icon;
  final Color tone;
  final String tag;
  final Widget bar;

  /// Coloured like the parts of [bar] it names.
  final List<LegendPart> caption;

  @override
  Widget build(BuildContext context) {
    final person = this.person;
    if (person == null) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(top: OrbitSpacing.sm),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          PersonLink(
            person: person,
            trailing: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(icon, size: _iconSize, color: tone),
                const SizedBox(width: OrbitSpacing.xs),
                Text(
                  tag,
                  style: context.text.labelMedium?.copyWith(color: tone),
                ),
              ],
            ),
          ),
          const SizedBox(height: OrbitSpacing.xs),
          bar,
          LegendCaption(parts: caption),
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: TextButton.icon(
              onPressed: () => showPlanSheet(context, personId: person.id),
              icon: const Icon(Icons.event_outlined),
              label: const Text('Plan something'),
            ),
          ),
        ],
      ),
    );
  }

  static const double _iconSize = 16;
}

class _MistakeItem extends StatelessWidget {
  const _MistakeItem({required this.stat});

  final MistakeStat stat;

  @override
  Widget build(BuildContext context) {
    final tone = InsightColors.often(context.colors, stat.recentCount);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: OrbitSpacing.sm),
      child: Row(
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
                  style: context.text.bodySmall?.copyWith(color: tone),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
