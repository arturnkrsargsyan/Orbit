import 'package:material_ui/material_ui.dart';
import 'package:orbit/presentation/core/extensions/context_x.dart';
import 'package:orbit/presentation/core/theme/theme.dart';
import 'package:orbit/presentation/insights/utils/locked_insight.dart';
import 'package:orbit/presentation/insights/widgets/locked_insight_row.dart';
import 'package:orbit_core/orbit_core.dart';

/// Overview for someone just starting: one line, then the insights nearest
/// to showing, so it's clear what to log (Stage 09 answers).
class GettingStarted extends StatelessWidget {
  const GettingStarted({required this.report, super.key});

  final InsightReport report;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Insights appear as you log. These are closest.',
          style: context.text.bodyLarge,
        ),
        const SizedBox(height: OrbitSpacing.md),
        for (final locked in LockedInsight.closest(report))
          LockedInsightRow(locked: locked),
      ],
    );
  }
}
