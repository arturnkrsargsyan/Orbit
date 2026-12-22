import 'package:material_ui/material_ui.dart';
import 'package:orbit/presentation/insights/utils/insight_texts.dart';
import 'package:orbit/presentation/insights/widgets/insight_card.dart';
import 'package:orbit/presentation/insights/widgets/person_link.dart';
import 'package:orbit/presentation/plans/widgets/plan_sheet.dart';
import 'package:orbit_core/orbit_core.dart';

/// A few people to get in touch with, each with one reason in words and a
/// way to plan something (vault: D057).
class ReachOutCard extends StatelessWidget {
  const ReachOutCard({required this.people, super.key});

  final List<ReachOut> people;

  @override
  Widget build(BuildContext context) {
    return InsightCard(
      title: 'Reach out',
      children: [
        for (final item in people)
          PersonLink(
            person: item.person,
            subtitle: InsightTexts.reachOut(item),
            trailing: IconButton(
              tooltip: 'Plan something with ${item.person.name}',
              icon: const Icon(Icons.event_outlined),
              onPressed: () => showPlanSheet(context, personId: item.person.id),
            ),
          ),
      ],
    );
  }
}
