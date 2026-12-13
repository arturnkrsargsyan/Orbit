import 'package:material_ui/material_ui.dart';
import 'package:orbit/presentation/core/extensions/context_x.dart';
import 'package:orbit/presentation/core/theme/theme.dart';
import 'package:orbit/presentation/insights/visuals/segment_bar.dart';

/// One step of a [FunnelChart].
typedef FunnelStep = ({String label, int count});

/// Steps narrowing from the first. Each step's label and count sit on a
/// line above its bar, so a narrow bar never cuts them; the bar is its
/// share of the first, deepening in the accent; the share kept from the
/// step before is on the right ("75%").
class FunnelChart extends StatelessWidget {
  const FunnelChart({required this.steps, super.key});

  final List<FunnelStep> steps;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final first = steps.first.count;
    final secondary = context.text.labelMedium?.copyWith(
      color: colors.textSecondary,
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final (i, step) in steps.indexed) ...[
          if (i > 0) const SizedBox(height: OrbitSpacing.sm),
          Row(
            children: [
              Text(step.label, style: context.text.bodyMedium),
              const SizedBox(width: OrbitSpacing.sm),
              Text(
                '${step.count}',
                style: context.text.bodyMedium?.copyWith(
                  fontWeight: FontWeight.w600,
                ),
              ),
              const Spacer(),
              if (i > 0 && steps[i - 1].count > 0)
                Text(
                  '${(100 * step.count / steps[i - 1].count).round()}%',
                  style: secondary,
                ),
            ],
          ),
          const SizedBox(height: OrbitSpacing.xxs),
          SegmentBar(
            segments: [
              (
                share: first == 0 ? 0 : step.count / first,
                color: Color.lerp(
                  colors.accentSoft,
                  colors.accent,
                  steps.length == 1 ? 1 : i / (steps.length - 1),
                )!,
              ),
            ],
          ),
        ],
      ],
    );
  }
}
