import 'package:material_ui/material_ui.dart';
import 'package:orbit/presentation/insights/overview/follow_through_card.dart';
import 'package:orbit/presentation/insights/overview/getting_started.dart';
import 'package:orbit/presentation/insights/overview/worth_a_look_card.dart';
import 'package:orbit/presentation/insights/overview/your_week_card.dart';
import 'package:orbit/presentation/insights/utils/locked_insight.dart';
import 'package:orbit/presentation/insights/utils/worth_a_look.dart';
import 'package:orbit/presentation/insights/widgets/insight_tab_body.dart';
import 'package:orbit/presentation/insights/widgets/locked_insight_row.dart';
import 'package:orbit_core/orbit_core.dart';

/// The first Insights tab: your week, what's worth a look, and plans.
/// Until anything can be shown, what is closest to showing (Stage 09
/// answers).
class OverviewTab extends StatelessWidget {
  const OverviewTab({required this.report, required this.people, super.key});

  final InsightReport report;
  final Map<String, Person> people;

  @override
  Widget build(BuildContext context) {
    if (!LockedInsight.anyShown(report)) {
      return InsightTabBody(children: [GettingStarted(report: report)]);
    }
    final worth = WorthALook.of(report);
    final followThrough = report.followThrough.overall;
    return InsightTabBody(
      children: [
        YourWeekCard(report: report, people: people),
        if (worth.isNotEmpty) WorthALookCard(items: worth, people: people),
        if (followThrough.isLocked)
          LockedInsightRow(locked: LockedInsight.followThrough(followThrough))
        else
          FollowThroughCard(
            followThrough: report.followThrough,
            people: people,
          ),
      ],
    );
  }
}
