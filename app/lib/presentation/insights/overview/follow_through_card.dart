import 'package:material_ui/material_ui.dart';
import 'package:orbit/presentation/core/extensions/context_x.dart';
import 'package:orbit/presentation/insights/utils/insight_texts.dart';
import 'package:orbit/presentation/insights/widgets/insight_card.dart';
import 'package:orbit/presentation/insights/widgets/person_link.dart';
import 'package:orbit_core/orbit_core.dart';

/// How many plans you went through with, overall and with each person who
/// has enough ended plans.
class FollowThroughCard extends StatelessWidget {
  const FollowThroughCard({
    required this.followThrough,
    required this.people,
    super.key,
  });

  final PlanFollowThrough followThrough;
  final Map<String, Person> people;

  @override
  Widget build(BuildContext context) {
    final overall = followThrough.overall.value!;
    final perPerson = [
      for (final MapEntry(:key, :value) in followThrough.perPerson.entries)
        if ((value.value, people[key]) case (final value?, final person?))
          if (!person.isArchived) (person, value),
    ]..sort((a, b) => b.$2.ended.compareTo(a.$2.ended));
    final lockedPeople = followThrough.perPerson.length - perPerson.length;

    return InsightCard(
      title: 'Plans',
      basis: InsightTexts.basis(overall.ended, noun: 'ended plan'),
      children: [
        Text(
          'You followed through on ${overall.done} of ${overall.ended} '
          'plans (${InsightTexts.percent(overall.rate)}).',
          style: context.text.bodyLarge,
        ),
        for (final (person, value) in perPerson)
          PersonLink(
            person: person,
            trailing: Text(
              InsightTexts.followThrough(value),
              style: context.text.bodyMedium,
            ),
          ),
        if (lockedPeople > 0)
          Text(
            '${InsightTexts.count(lockedPeople, 'more person', 'more people')} '
            'once they have ${InsightThresholds.planFollowThroughMin} ended '
            'plans',
            style: context.text.bodySmall?.copyWith(
              color: context.colors.textSecondary,
            ),
          ),
      ],
    );
  }
}
