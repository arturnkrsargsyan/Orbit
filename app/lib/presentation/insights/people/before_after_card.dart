import 'package:material_ui/material_ui.dart';
import 'package:orbit/presentation/core/extensions/context_x.dart';
import 'package:orbit/presentation/core/theme/theme.dart';
import 'package:orbit/presentation/insights/utils/insight_texts.dart';
import 'package:orbit/presentation/insights/utils/locked_insight.dart';
import 'package:orbit/presentation/insights/widgets/insight_card.dart';
import 'package:orbit/presentation/insights/widgets/locked_insight_row.dart';
import 'package:orbit/presentation/interactions/utils/interaction_labels.dart';
import 'package:orbit_core/orbit_core.dart';

/// Your mood just before time with people against just after, overall and
/// per kind of interaction. Groups count once here (Stage 08 answers).
class BeforeAfterCard extends StatelessWidget {
  const BeforeAfterCard({
    required this.overall,
    required this.byType,
    super.key,
  });

  final Insight<MoodEffect> overall;
  final Map<InteractionType, Insight<MoodEffect>> byType;

  /// Within this, before and after read "about the same".
  static const double _sameWithin = 0.5;

  /// A hint of the kind, the size of the text beside it.
  static const double _iconSize = 18;

  @override
  Widget build(BuildContext context) {
    final effect = overall.value;
    if (effect == null) {
      return LockedInsightRow(
        locked: LockedInsight.beforeAfter(overall, 'Mood before and after'),
      );
    }
    final change = effect.change;
    final sentence = change.abs() < _sameWithin
        ? 'Your mood is about the same before and after time with people'
        : 'Your mood is ${InsightTexts.number(change.abs())} '
              '${change > 0 ? 'higher' : 'lower'} after time with people';
    final secondary = context.text.bodySmall?.copyWith(
      color: context.colors.textSecondary,
    );

    return InsightCard(
      title: 'Mood before and after',
      earlySign: overall.strength == InsightStrength.earlySign,
      basis: InsightTexts.basis(effect.count, group: effect.groupCount),
      children: [
        Text(
          '$sentence (${InsightTexts.number(effect.averageBefore)} → '
          '${InsightTexts.number(effect.averageAfter)}).',
          style: context.text.bodyLarge,
        ),
        for (final MapEntry(key: type, value: insight) in byType.entries)
          Row(
            children: [
              Icon(InteractionLabels.icon(type), size: _iconSize),
              const SizedBox(width: OrbitSpacing.sm),
              Expanded(
                child: Text(
                  InteractionLabels.type(type),
                  style: context.text.bodyMedium,
                ),
              ),
              if (insight.value case final value?)
                Text(
                  '${InsightTexts.signed(value.change)} · ${value.count}',
                  style: context.text.bodyMedium,
                )
              else
                Text(
                  '${insight.count} of ${insight.minCount}',
                  style: secondary,
                ),
            ],
          ),
      ],
    );
  }
}
