import 'package:material_ui/material_ui.dart';
import 'package:orbit/presentation/core/extensions/context_x.dart';
import 'package:orbit/presentation/core/theme/theme.dart';
import 'package:orbit/presentation/insights/utils/insight_texts.dart';
import 'package:orbit/presentation/insights/utils/locked_insight.dart';
import 'package:orbit/presentation/insights/visuals/diverging_bar.dart';
import 'package:orbit/presentation/insights/widgets/insight_card.dart';
import 'package:orbit/presentation/insights/widgets/insight_info.dart';
import 'package:orbit/presentation/insights/widgets/locked_insight_row.dart';
import 'package:orbit_core/orbit_core.dart';

/// Each tag against your usual, as a bar from a centre line: right in the
/// "better" colour when the average with that tag is higher, left in the
/// "worse" colour when lower (9e). Moods by mood tag, or ratings by interaction
/// tag.
class TagAveragesCard extends StatelessWidget {
  const TagAveragesCard({
    required this.title,
    required this.averages,
    required this.noun,
    required this.lockedNeeds,
    required this.info,
    super.key,
  });

  final String title;

  /// Highest first, only tags used enough.
  final List<TagAverage> averages;

  /// What is averaged: "mood", "rating".
  final String noun;
  final String lockedNeeds;

  /// What the card shows, for its ⓘ.
  final String info;

  /// The bars reach the edge at this many points from your usual.
  static const double _scale = 3;

  /// Room for the tag's name left of its bar.
  static const double _labelWidth = 96;

  @override
  Widget build(BuildContext context) {
    if (averages.isEmpty) {
      return LockedInsightRow(
        locked: LockedInsight(title: title, needs: lockedNeeds),
      );
    }
    final colors = context.colors;
    final secondary = context.text.bodySmall?.copyWith(
      color: colors.textSecondary,
    );
    return InsightCard(
      title: title,
      meta: 'usual ${InsightTexts.number(averages.first.overall)}',
      trailing: [InsightInfoButton(title: title, body: info)],
      children: [
        for (final tag in averages)
          Row(
            children: [
              SizedBox(
                width: _labelWidth,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      tag.tag.label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: context.text.bodyMedium,
                    ),
                    Text(InsightTexts.count(tag.count, noun), style: secondary),
                  ],
                ),
              ),
              const SizedBox(width: OrbitSpacing.sm),
              Expanded(
                child: DivergingBar(value: tag.difference, maxAbs: _scale),
              ),
              const SizedBox(width: OrbitSpacing.sm),
              Text(
                InsightTexts.signed(tag.difference),
                style: context.text.titleSmall,
              ),
            ],
          ),
      ],
    );
  }
}
