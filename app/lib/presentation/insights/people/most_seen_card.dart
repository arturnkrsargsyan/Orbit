import 'package:material_ui/material_ui.dart';
import 'package:orbit/presentation/core/extensions/context_x.dart';
import 'package:orbit/presentation/insights/utils/insight_colors.dart';
import 'package:orbit/presentation/insights/utils/insight_texts.dart';
import 'package:orbit/presentation/insights/visuals/segment_bar.dart';
import 'package:orbit/presentation/insights/widgets/insight_card.dart';
import 'package:orbit/presentation/insights/widgets/person_link.dart';
import 'package:orbit_core/orbit_core.dart';

/// Who you've seen most in the last 30 days: a bar each against the top, with a
/// mark at your usual with them; the "worse" colour when it's less than usual.
class MostSeenCard extends StatelessWidget {
  const MostSeenCard({
    required this.frequencies,
    required this.people,
    super.key,
  });

  /// Most seen first.
  final List<PersonFrequency> frequencies;
  final Map<String, Person> people;

  /// A short list: the top of it is the point.
  static const int _shown = 5;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final rows = [
      for (final f in frequencies)
        if (f.recent > 0)
          if (people[f.personId] case final person?) (f, person),
    ].take(_shown).toList();
    final period = frequencies.first.period;
    final top = rows
        .map((r) => [r.$1.recent.toDouble(), r.$1.usualPerPeriod ?? 0])
        .expand((v) => v)
        .reduce((a, b) => a > b ? a : b);
    return InsightCard(
      title: 'Who you see most',
      meta: 'last $period days',
      children: [
        for (final (frequency, person) in rows)
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              PersonLink(
                person: person,
                trailing: Text(
                  '${frequency.recent}×',
                  style: context.text.titleSmall,
                ),
              ),
              SegmentBar(
                segments: [
                  (
                    share: frequency.recent / top,
                    color: frequency.isLessThanUsual ?? false
                        ? InsightColors.bad(colors)
                        : colors.accent,
                  ),
                ],
                markers: [
                  if (frequency.usualPerPeriod case final usual?) usual / top,
                ],
              ),
              if (frequency.usualPerPeriod case final usual?)
                Text(
                  '${frequency.isLessThanUsual! ? 'less than usual · ' : ''}'
                  'usually about ${InsightTexts.count(usual.round(), 'time')}',
                  style: context.text.bodySmall?.copyWith(
                    color: colors.textSecondary,
                  ),
                ),
            ],
          ),
      ],
    );
  }
}
