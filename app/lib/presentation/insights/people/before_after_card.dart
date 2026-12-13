import 'package:material_ui/material_ui.dart';
import 'package:orbit/presentation/core/extensions/context_x.dart';
import 'package:orbit/presentation/core/theme/theme.dart';
import 'package:orbit/presentation/insights/utils/insight_colors.dart';
import 'package:orbit/presentation/insights/utils/insight_texts.dart';
import 'package:orbit/presentation/insights/utils/locked_insight.dart';
import 'package:orbit/presentation/insights/visuals/diverging_bar.dart';
import 'package:orbit/presentation/insights/visuals/score_dumbbell.dart';
import 'package:orbit/presentation/insights/widgets/change_chip.dart';
import 'package:orbit/presentation/insights/widgets/confidence_meter.dart';
import 'package:orbit/presentation/insights/widgets/insight_card.dart';
import 'package:orbit/presentation/insights/widgets/locked_insight_row.dart';
import 'package:orbit/presentation/interactions/utils/interaction_labels.dart';
import 'package:orbit_core/orbit_core.dart';

/// Your mood just before time with people against just after: on the
/// scale overall, then a bar per kind of interaction. A kind without
/// enough yet says how many more it needs (9e). Groups count once here
/// (Stage 08 answers).
class BeforeAfterCard extends StatelessWidget {
  const BeforeAfterCard({
    required this.overall,
    required this.byType,
    super.key,
  });

  final Insight<MoodEffect> overall;
  final Map<InteractionType, Insight<MoodEffect>> byType;

  /// A hint of the kind, the size of the text beside it.
  static const double _iconSize = 18;

  /// Room for the longest kind ("In person") left of its bar.
  static const double _labelWidth = 92;

  /// A change this big reaches the end of a bar.
  static const double _barScale = 3;

  @override
  Widget build(BuildContext context) {
    final effect = overall.value;
    if (effect == null) {
      return LockedInsightRow(
        locked: LockedInsight.beforeAfter(overall, 'Mood before and after'),
      );
    }
    final colors = context.colors;
    final secondary = context.text.bodySmall?.copyWith(
      color: colors.textSecondary,
    );

    return InsightCard(
      title: 'Mood before and after',
      subtitle: 'Time with people, all kinds',
      trailing: [ChangeChip(change: effect.change)],
      basis: InsightTexts.basis(effect.count, group: effect.groupCount),
      children: [
        ScoreDumbbell(
          from: effect.averageBefore,
          to: effect.averageAfter,
          fromLabel: 'before ${InsightTexts.number(effect.averageBefore)}',
          toLabel: 'after ${InsightTexts.number(effect.averageAfter)}',
        ),
        ConfidenceMeter(insight: overall),
        Text('By kind', style: context.text.titleSmall),
        for (final MapEntry(key: type, value: insight) in byType.entries)
          Row(
            children: [
              Icon(InteractionLabels.icon(type), size: _iconSize),
              const SizedBox(width: OrbitSpacing.sm),
              SizedBox(
                width: _labelWidth,
                child: Text(
                  InteractionLabels.type(type),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: context.text.bodyMedium,
                ),
              ),
              if (insight.value case final value?) ...[
                Expanded(
                  child: DivergingBar(value: value.change, maxAbs: _barScale),
                ),
                const SizedBox(width: OrbitSpacing.sm),
                Text(
                  InsightTexts.signed(value.change),
                  style: context.text.titleSmall?.copyWith(
                    color: value.change >= 0
                        ? InsightColors.good(colors)
                        : InsightColors.bad(colors),
                  ),
                ),
              ] else
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('needs ${insight.remaining} more', style: secondary),
                      const SizedBox(height: OrbitSpacing.xxs),
                      LinearProgressIndicator(
                        value: insight.count / insight.minCount,
                        borderRadius: OrbitRadii.pillAll,
                        color: colors.textSecondary,
                        backgroundColor: colors.surfaceMuted,
                      ),
                    ],
                  ),
                ),
            ],
          ),
      ],
    );
  }
}
