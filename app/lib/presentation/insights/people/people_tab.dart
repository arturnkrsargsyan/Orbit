import 'package:material_ui/material_ui.dart';
import 'package:orbit/presentation/insights/people/before_after_card.dart';
import 'package:orbit/presentation/insights/people/circle_card.dart';
import 'package:orbit/presentation/insights/people/closer_wishes_card.dart';
import 'package:orbit/presentation/insights/people/most_seen_card.dart';
import 'package:orbit/presentation/insights/people/never_logged_card.dart';
import 'package:orbit/presentation/insights/people/people_effect_cards.dart';
import 'package:orbit/presentation/insights/people/rhythms_card.dart';
import 'package:orbit/presentation/insights/widgets/insight_tab_body.dart';
import 'package:orbit_core/orbit_core.dart';

/// "Who": who lifts and drains you, mood before and after by kind of
/// interaction, rhythms, who you see most, closer wishes, and close people
/// never logged (Stage 09 answers).
class PeopleTab extends StatelessWidget {
  const PeopleTab({
    required this.report,
    required this.people,
    required this.neverLoggedMinCloseness,
    super.key,
  });

  final InsightReport report;
  final Map<String, Person> people;
  final int neverLoggedMinCloseness;

  @override
  Widget build(BuildContext context) {
    return InsightTabBody(
      children: [
        if (report.circle.people > 0) CircleCard(circle: report.circle),
        ...PeopleEffectCards.of(report.people, people),
        BeforeAfterCard(
          overall: report.beforeAfter,
          byType: report.beforeAfterByType,
        ),
        RhythmsCard(rhythms: report.rhythms, people: people),
        if (report.frequencies.any((f) => f.recent > 0))
          MostSeenCard(frequencies: report.frequencies, people: people),
        if (report.closerWishes.isNotEmpty)
          CloserWishesCard(wishes: report.closerWishes),
        NeverLoggedCard(
          people: report.neverLogged,
          minCloseness: neverLoggedMinCloseness,
        ),
      ],
    );
  }
}
