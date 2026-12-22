import 'package:material_ui/material_ui.dart';
import 'package:orbit/presentation/insights/people/before_after_card.dart';
import 'package:orbit/presentation/insights/people/most_seen_card.dart';
import 'package:orbit/presentation/insights/people/people_effect_cards.dart';
import 'package:orbit/presentation/insights/people/rhythms_card.dart';
import 'package:orbit/presentation/insights/widgets/insight_tab_body.dart';
import 'package:orbit_core/orbit_core.dart';

/// "Who": who lifts and drains you, mood before and after by kind of
/// interaction, rhythms and who you see most (Stage 09 answers). Who to
/// get in touch with is on Overview.
class PeopleTab extends StatelessWidget {
  const PeopleTab({required this.report, required this.people, super.key});

  final InsightReport report;
  final Map<String, Person> people;

  @override
  Widget build(BuildContext context) {
    return InsightTabBody(
      children: [
        ...PeopleEffectCards.of(report.people, people),
        BeforeAfterCard(
          overall: report.beforeAfter,
          byType: report.beforeAfterByType,
        ),
        RhythmsCard(rhythms: report.rhythms, people: people),
        if (report.frequencies.any((f) => f.recent > 0))
          MostSeenCard(frequencies: report.frequencies, people: people),
      ],
    );
  }
}
