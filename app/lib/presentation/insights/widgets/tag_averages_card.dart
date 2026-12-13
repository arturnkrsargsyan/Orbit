import 'package:material_ui/material_ui.dart';
import 'package:orbit/presentation/core/extensions/context_x.dart';
import 'package:orbit/presentation/core/theme/theme.dart';
import 'package:orbit/presentation/core/ui/widgets/score_dot.dart';
import 'package:orbit/presentation/insights/utils/insight_texts.dart';
import 'package:orbit/presentation/insights/utils/locked_insight.dart';
import 'package:orbit/presentation/insights/widgets/insight_card.dart';
import 'package:orbit/presentation/insights/widgets/locked_insight_row.dart';
import 'package:orbit_core/orbit_core.dart';

/// The average with each tag against your usual: moods by mood tag, or
/// ratings by interaction tag. Says "on tired days", never "tired makes".
class TagAveragesCard extends StatelessWidget {
  const TagAveragesCard({
    required this.title,
    required this.averages,
    required this.noun,
    required this.lockedNeeds,
    super.key,
  });

  final String title;

  /// Highest first, only tags used enough.
  final List<TagAverage> averages;

  /// What is averaged: "mood", "rating".
  final String noun;
  final String lockedNeeds;

  /// Within this of your usual reads "about your usual".
  static const double _sameWithin = 0.3;

  @override
  Widget build(BuildContext context) {
    if (averages.isEmpty) {
      return LockedInsightRow(
        locked: LockedInsight(title: title, needs: lockedNeeds),
      );
    }
    final secondary = context.text.bodySmall?.copyWith(
      color: context.colors.textSecondary,
    );
    return InsightCard(
      title: title,
      subtitle: 'Your usual: ${InsightTexts.number(averages.first.overall)}',
      children: [
        for (final tag in averages)
          Row(
            children: [
              ScoreDot(
                score: Score(tag.average.round().clamp(Score.min, Score.max)),
              ),
              const SizedBox(width: OrbitSpacing.sm),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '${tag.tag.label} · ${InsightTexts.number(tag.average)}',
                      style: context.text.bodyMedium,
                    ),
                    Text(
                      '${_against(tag.difference)} · '
                      '${InsightTexts.count(tag.count, noun)}',
                      style: secondary,
                    ),
                  ],
                ),
              ),
            ],
          ),
      ],
    );
  }

  static String _against(double difference) => difference.abs() < _sameWithin
      ? 'about your usual'
      : '${InsightTexts.number(difference.abs())} '
            '${difference > 0 ? 'above' : 'below'} your usual';
}
