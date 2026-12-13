import 'package:material_ui/material_ui.dart';
import 'package:orbit/presentation/core/extensions/context_x.dart';
import 'package:orbit/presentation/core/theme/theme.dart';
import 'package:orbit/presentation/insights/utils/insight_texts.dart';
import 'package:orbit/presentation/insights/utils/locked_insight.dart';
import 'package:orbit/presentation/insights/widgets/insight_card.dart';
import 'package:orbit/presentation/insights/widgets/locked_insight_row.dart';
import 'package:orbit/presentation/insights/widgets/person_link.dart';
import 'package:orbit_core/orbit_core.dart';

/// How often you usually meet each person, and who is drifting: well past
/// their usual gap (Stage 08 thresholds). Drifting people first.
class RhythmsCard extends StatelessWidget {
  const RhythmsCard({required this.rhythms, required this.people, super.key});

  final List<PersonRhythm> rhythms;
  final Map<String, Person> people;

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
      subtitle: 'How often you usually meet, and when you last did',
      children: [
        for (final (rhythm, person) in shown)
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              PersonLink(
                person: person,
                trailing: Text(
                  'every ~${InsightTexts.span(rhythm.usualGapDays)}',
                  style: context.text.bodyMedium,
                ),
              ),
              Row(
                children: [
                  if (rhythm.isDrifting) ...[
                    Icon(
                      Icons.trending_down,
                      size: _iconSize,
                      color: colors.accent,
                    ),
                    const SizedBox(width: OrbitSpacing.xs),
                  ],
                  Expanded(
                    child: Text(
                      '${rhythm.isDrifting ? 'Drifting · ' : ''}'
                      'last time ${InsightTexts.ago(rhythm.daysSinceLast)}',
                      style: context.text.bodySmall?.copyWith(
                        color: rhythm.isDrifting
                            ? colors.accent
                            : colors.textSecondary,
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        if (locked > 0) LockedInsightRow(locked: lockedLine),
      ],
    );
  }

  /// Small, beside a line of small text.
  static const double _iconSize = 16;

  /// How far past the usual gap: drifting people come first.
  static double _overdue(Rhythm rhythm) =>
      rhythm.daysSinceLast / rhythm.usualGapDays;
}
