import 'package:material_ui/material_ui.dart';
import 'package:orbit/presentation/core/extensions/context_x.dart';
import 'package:orbit/presentation/insights/utils/insight_colors.dart';
import 'package:orbit/presentation/insights/utils/insight_texts.dart';
import 'package:orbit/presentation/insights/utils/locked_insight.dart';
import 'package:orbit/presentation/insights/visuals/segment_bar.dart';
import 'package:orbit/presentation/insights/widgets/insight_card.dart';
import 'package:orbit/presentation/insights/widgets/legend_caption.dart';
import 'package:orbit/presentation/insights/widgets/locked_insight_row.dart';
import 'package:orbit/presentation/insights/widgets/person_link.dart';
import 'package:orbit_core/orbit_core.dart';

/// How often you usually meet each person and how long it's been, as a bar: the
/// time since you last met, against a marker at the usual gap. "Better" colour
/// inside it, "worse" when drifting (9e). Drifting people first.
class RhythmsCard extends StatelessWidget {
  const RhythmsCard({required this.rhythms, required this.people, super.key});

  final List<PersonRhythm> rhythms;
  final Map<String, Person> people;

  /// The bar shows up to twice the usual gap, so the marker sits midway
  /// unless it's been longer.
  static const double _usualShare = 0.5;

  @override
  Widget build(BuildContext context) {
    final shown = [
      for (final r in rhythms)
        if ((r.rhythm.value, people[r.personId]) case (
          final rhythm?,
          final person?,
        ))
          (rhythm, person),
    ]..sort((a, b) => _overdue(b.$1).compareTo(_overdue(a.$1)));
    final locked = rhythms.length - shown.length;
    final lockedLine = LockedInsight(
      title: shown.isEmpty
          ? 'Your rhythm with people'
          : InsightTexts.count(locked, 'more person', 'more people'),
      needs:
          'Shows once you’ve met someone on '
          '${InsightThresholds.rhythmMinInteractions} different days',
    );
    if (shown.isEmpty) return LockedInsightRow(locked: lockedLine);

    final colors = context.colors;
    return InsightCard(
      title: 'Rhythm',
      subtitle: 'Time since you last met · the mark is your usual gap',
      children: [
        for (final (rhythm, person) in shown)
          Builder(
            builder: (context) {
              final scale = [
                rhythm.usualGapDays / _usualShare,
                rhythm.daysSinceLast.toDouble(),
              ].reduce((a, b) => a > b ? a : b);
              final tone = rhythm.isDrifting
                  ? InsightColors.bad(colors)
                  : rhythm.daysSinceLast <= rhythm.usualGapDays
                  ? InsightColors.good(colors)
                  : colors.textSecondary;
              return Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  PersonLink(
                    person: person,
                    trailing: rhythm.isDrifting
                        ? Text(
                            'drifting',
                            style: context.text.labelMedium?.copyWith(
                              color: tone,
                            ),
                          )
                        : null,
                  ),
                  SegmentBar(
                    segments: [
                      (share: rhythm.daysSinceLast / scale, color: tone),
                    ],
                    markers: [rhythm.usualGapDays / scale],
                  ),
                  // The bar's colour, then the mark's.
                  LegendCaption(
                    parts: [
                      (
                        text:
                            'last time ${InsightTexts.ago(rhythm.daysSinceLast)}',
                        color: tone,
                      ),
                      (
                        text:
                            'usually every '
                            '~${InsightTexts.span(rhythm.usualGapDays)}',
                        color: colors.textPrimary,
                      ),
                    ],
                  ),
                ],
              );
            },
          ),
        if (locked > 0) LockedInsightRow(locked: lockedLine),
      ],
    );
  }

  /// How far past the usual gap: drifting people come first.
  static double _overdue(Rhythm rhythm) =>
      rhythm.daysSinceLast / rhythm.usualGapDays;
}
