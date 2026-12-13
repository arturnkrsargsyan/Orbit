import 'package:material_ui/material_ui.dart';
import 'package:orbit/presentation/core/extensions/context_x.dart';
import 'package:orbit/presentation/core/theme/theme.dart';
import 'package:orbit/presentation/insights/utils/insight_colors.dart';
import 'package:orbit/presentation/insights/utils/insight_texts.dart';
import 'package:orbit/presentation/insights/visuals/funnel_chart.dart';
import 'package:orbit/presentation/insights/visuals/segment_bar.dart';
import 'package:orbit/presentation/insights/widgets/insight_card.dart';
import 'package:orbit/presentation/insights/widgets/kpi_tile.dart';
import 'package:orbit/presentation/insights/widgets/person_link.dart';
import 'package:orbit_core/orbit_core.dart';

/// Plans as a funnel, made → ended → done → logged, with the share that
/// was done and each person's follow-through as a bar (9e).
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
    final colors = context.colors;
    final funnel = followThrough.funnel;
    final overall = followThrough.overall.value;
    final perPerson = [
      for (final MapEntry(:key, :value) in followThrough.perPerson.entries)
        if ((value.value, people[key]) case (final value?, final person?))
          if (!person.isArchived) (person, value),
    ]..sort((a, b) => b.$2.ended.compareTo(a.$2.ended));

    return InsightCard(
      title: 'Plans',
      meta: 'all time',
      basis: overall == null
          ? 'Follow-through shows at ${InsightThresholds.planFollowThroughMin} '
                'ended plans (${followThrough.overall.count} so far)'
          : InsightTexts.basis(overall.ended, noun: 'ended plan'),
      children: [
        if (overall != null)
          KpiTile(
            label: 'Followed through',
            value: InsightTexts.percent(overall.rate),
          ),
        FunnelChart(
          steps: [
            (label: 'Made', count: funnel.made),
            (label: 'Ended', count: funnel.ended),
            (label: 'Done', count: funnel.done),
            (label: 'Logged', count: funnel.logged),
          ],
        ),
        for (final (person, value) in perPerson)
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              PersonLink(
                person: person,
                trailing: Text(
                  '${value.done}/${value.ended}',
                  style: context.text.titleSmall,
                ),
              ),
              SegmentBar(
                segments: [
                  (share: value.rate, color: InsightColors.good(colors)),
                  (
                    share: 1,
                    color: InsightColors.wash(InsightColors.bad(colors)),
                  ),
                ],
              ),
              const SizedBox(height: OrbitSpacing.xs),
            ],
          ),
      ],
    );
  }
}
