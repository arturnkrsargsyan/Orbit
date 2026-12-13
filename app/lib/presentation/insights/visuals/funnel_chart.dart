import 'package:material_ui/material_ui.dart';
import 'package:orbit/presentation/core/extensions/context_x.dart';
import 'package:orbit/presentation/core/theme/theme.dart';

/// One step of a [FunnelChart].
typedef FunnelStep = ({String label, int count});

/// Steps narrowing from the first: each bar as wide as its share of the
/// first, deepening in the accent, with the share kept from the step
/// before ("75%").
class FunnelChart extends StatelessWidget {
  const FunnelChart({required this.steps, super.key});

  final List<FunnelStep> steps;

  /// Narrow steps still fit their label.
  static const double _minShare = 0.32;
  static const double _barHeight = 28;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final first = steps.first.count;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final (i, step) in steps.indexed) ...[
          if (i > 0) const SizedBox(height: OrbitSpacing.xs),
          Row(
            children: [
              Expanded(
                child: LayoutBuilder(
                  builder: (context, constraints) {
                    final share = first == 0 ? 0.0 : step.count / first;
                    final fill = Color.lerp(
                      colors.accentSoft,
                      colors.accent,
                      steps.length == 1 ? 1 : i / (steps.length - 1),
                    )!;
                    return Align(
                      alignment: AlignmentDirectional.centerStart,
                      child: Container(
                        width:
                            constraints.maxWidth * share.clamp(_minShare, 1.0),
                        height: _barHeight,
                        alignment: AlignmentDirectional.centerStart,
                        padding: const EdgeInsets.symmetric(
                          horizontal: OrbitSpacing.sm,
                        ),
                        decoration: BoxDecoration(
                          color: fill,
                          borderRadius: OrbitRadii.smAll,
                        ),
                        child: Text(
                          '${step.label} · ${step.count}',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: context.text.labelMedium?.copyWith(
                            color: ColorContrast.textOn(fill),
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    );
                  },
                ),
              ),
              SizedBox(
                width: _shareWidth,
                child: Text(
                  i == 0 || steps[i - 1].count == 0
                      ? ''
                      : '${(100 * step.count / steps[i - 1].count).round()}%',
                  textAlign: TextAlign.end,
                  style: context.text.labelMedium?.copyWith(
                    color: colors.textSecondary,
                  ),
                ),
              ),
            ],
          ),
        ],
      ],
    );
  }

  /// Room for "100%".
  static const double _shareWidth = 44;
}
