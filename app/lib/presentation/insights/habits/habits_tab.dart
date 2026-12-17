import 'package:material_ui/material_ui.dart';
import 'package:orbit/presentation/insights/habits/mistakes_card.dart';
import 'package:orbit/presentation/insights/widgets/insight_tab_body.dart';
import 'package:orbit/presentation/insights/widgets/tag_averages_card.dart';
import 'package:orbit_core/orbit_core.dart';

/// "What do I keep doing": mistakes that come back, and how interactions
/// go with each tag (Stage 09 answers).
class HabitsTab extends StatelessWidget {
  const HabitsTab({required this.report, super.key});

  final InsightReport report;

  @override
  Widget build(BuildContext context) {
    return InsightTabBody(
      children: [
        MistakesCard(mistakes: report.mistakes, today: report.today),
        TagAveragesCard(
          title: 'Ratings by tag',
          averages: report.interactionTags,
          noun: 'rating',
          lockedNeeds:
              'Shows an interaction tag once it’s on '
              '${InsightThresholds.tagMin} rated interactions',
          info:
              'For each interaction tag on at least '
              '${InsightThresholds.tagMin} rated interactions: how you rated '
              'those on average, against your usual rating (the centre line). '
              'Right and orange: rated higher than usual. Left and blue: '
              'lower.',
        ),
      ],
    );
  }
}
