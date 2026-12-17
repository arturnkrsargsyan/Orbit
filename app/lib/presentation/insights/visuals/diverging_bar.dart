import 'package:material_ui/material_ui.dart';
import 'package:orbit/presentation/core/extensions/context_x.dart';
import 'package:orbit/presentation/core/theme/theme.dart';
import 'package:orbit/presentation/insights/utils/insight_colors.dart';

/// A bar from a centre line: right in the "better" colour above it, left in
/// the "worse" colour below.
/// For changes around zero or around your usual.
class DivergingBar extends StatelessWidget {
  const DivergingBar({required this.value, required this.maxAbs, super.key});

  final double value;

  /// The value that reaches the edge; larger ones stop there.
  final double maxAbs;

  static const double _height = 10;
  static const double _lineOverhang = 3;

  /// A hairline: the centre is a reference, not a value.
  static const double _lineWidth = 1;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final share = maxAbs <= 0 ? 0.0 : (value.abs() / maxAbs).clamp(0.0, 1.0);
    final color = value >= 0
        ? InsightColors.good(colors)
        : InsightColors.bad(colors);
    return SizedBox(
      height: _height + 2 * _lineOverhang,
      child: LayoutBuilder(
        builder: (context, constraints) {
          final half = constraints.maxWidth / 2;
          final length = share * half;
          return Stack(
            children: [
              Positioned(
                left: value >= 0 ? half : half - length,
                width: length,
                top: _lineOverhang,
                height: _height,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    color: color,
                    borderRadius: value >= 0
                        ? const BorderRadius.horizontal(
                            right: Radius.circular(OrbitRadii.sm),
                          )
                        : const BorderRadius.horizontal(
                            left: Radius.circular(OrbitRadii.sm),
                          ),
                  ),
                ),
              ),
              Positioned(
                left: half - _lineWidth / 2,
                width: _lineWidth,
                top: 0,
                bottom: 0,
                child: ColoredBox(color: colors.textSecondary),
              ),
            ],
          );
        },
      ),
    );
  }
}
