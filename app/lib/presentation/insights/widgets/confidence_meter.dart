import 'package:material_ui/material_ui.dart';
import 'package:orbit/presentation/core/extensions/context_x.dart';
import 'package:orbit/presentation/core/theme/theme.dart';
import 'package:orbit/presentation/insights/widgets/insight_info.dart';
import 'package:orbit_core/orbit_core.dart';

/// How much stands behind an early sign: a dot per record up to the count
/// that makes it a finding (●●●○○). Tap for what it means. Shows nothing
/// once it's a finding.
class ConfidenceMeter extends StatelessWidget {
  const ConfidenceMeter({required this.insight, super.key});

  final Insight<Object?> insight;

  static const double _dot = 7;
  static const double _gap = 3;

  @override
  Widget build(BuildContext context) {
    if (insight.strength != InsightStrength.earlySign) {
      return const SizedBox.shrink();
    }
    final colors = context.colors;
    final total = insight.confidentCount;
    return Semantics(
      button: true,
      label: 'Early sign: ${insight.count} of $total records',
      excludeSemantics: true,
      child: InkWell(
        borderRadius: OrbitRadii.pillAll,
        onTap: () => showInsightInfo(
          context,
          title: InsightInfoTexts.earlySignTitle,
          body:
              '${InsightInfoTexts.earlySign}\n\nThis one: ${insight.count} '
              'of $total.',
        ),
        child: Padding(
          padding: const EdgeInsets.all(OrbitSpacing.xs),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              for (var i = 0; i < total; i++)
                Container(
                  width: _dot,
                  height: _dot,
                  margin: const EdgeInsets.only(left: _gap),
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: i < insight.count ? colors.accent : null,
                    border: Border.all(color: colors.accent),
                  ),
                ),
              const SizedBox(width: OrbitSpacing.xs),
              Text(
                'Early sign',
                style: context.text.labelSmall?.copyWith(
                  color: colors.textSecondary,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
