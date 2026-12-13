import 'package:material_ui/material_ui.dart';
import 'package:orbit/presentation/core/extensions/context_x.dart';
import 'package:orbit/presentation/insights/utils/insight_texts.dart';
import 'package:orbit/presentation/insights/widgets/insight_card.dart';
import 'package:orbit/presentation/insights/widgets/person_link.dart';
import 'package:orbit_core/orbit_core.dart';

/// Who you've seen most in the last 30 days, against your usual with them.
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
    final rows = [
      for (final f in frequencies)
        if (f.recent > 0)
          if (people[f.personId] case final person?) (f, person),
    ].take(_shown);
    final period = frequencies.first.period;
    return InsightCard(
      title: 'Who you see most',
      subtitle: 'The last $period days',
      children: [
        for (final (frequency, person) in rows)
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              PersonLink(
                person: person,
                trailing: Text(
                  InsightTexts.count(frequency.recent, 'time'),
                  style: context.text.bodyMedium,
                ),
              ),
              if (frequency.usualPerPeriod case final usual?)
                Text(
                  '${frequency.isLessThanUsual! ? 'Less than usual · ' : ''}'
                  'usually about ${usual.round()}',
                  style: context.text.bodySmall?.copyWith(
                    color: context.colors.textSecondary,
                  ),
                ),
            ],
          ),
      ],
    );
  }
}
