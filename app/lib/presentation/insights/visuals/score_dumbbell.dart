import 'package:material_ui/material_ui.dart';
import 'package:orbit/presentation/core/extensions/context_x.dart';
import 'package:orbit/presentation/core/theme/theme.dart';
import 'package:orbit/presentation/insights/utils/insight_colors.dart';
import 'package:orbit_core/orbit_core.dart';

/// Two values on the 1–10 scale joined by a line: before and after, last
/// week and this. Each dot in its mood colour; the ends of the scale
/// labelled.
class ScoreDumbbell extends StatelessWidget {
  const ScoreDumbbell({
    required this.from,
    required this.to,
    required this.fromLabel,
    required this.toLabel,
    super.key,
  });

  final double from;
  final double to;

  /// Under the two dots: "last 5.8", "this 6.4".
  final String fromLabel;
  final String toLabel;

  static const double _dot = 16;
  static const double _track = 2;

  /// The stretch between the two values, a little bolder than the track.
  static const double _span = 4;

  /// A ring in the card's colour keeps overlapping dots apart.
  static const double _dotRing = 2;
  static const double _labelGap = OrbitSpacing.xs;

  /// One line of small labels under the dots.
  static const double _labelHeight = 18;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final small = context.text.labelSmall?.copyWith(
      color: colors.textSecondary,
    );
    return Semantics(
      label: '$fromLabel, $toLabel',
      excludeSemantics: true,
      child: Row(
        children: [
          Text('${Score.min}', style: small),
          const SizedBox(width: OrbitSpacing.sm),
          Expanded(
            child: LayoutBuilder(
              builder: (context, constraints) {
                final width = constraints.maxWidth - _dot;
                double x(double v) =>
                    width * (v - Score.min) / (Score.max - Score.min);
                final a = x(from);
                final b = x(to);
                Widget dot(double left, double value) => Positioned(
                  left: left,
                  top: 0,
                  width: _dot,
                  height: _dot,
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: InsightColors.score(colors, value),
                      border: Border.all(
                        color: colors.surface,
                        width: _dotRing,
                      ),
                    ),
                  ),
                );
                Widget label(double left, String text, {required bool end}) =>
                    Positioned(
                      top: _dot + _labelGap,
                      left: end ? null : (left).clamp(0, constraints.maxWidth),
                      right: end
                          ? (constraints.maxWidth - left - _dot).clamp(
                              0,
                              constraints.maxWidth,
                            )
                          : null,
                      child: Text(text, style: small),
                    );
                final lowFirst = a <= b;
                return SizedBox(
                  height: _dot + _labelGap + _labelHeight,
                  child: Stack(
                    clipBehavior: Clip.none,
                    children: [
                      Positioned(
                        left: _dot / 2,
                        right: _dot / 2,
                        top: (_dot - _track) / 2,
                        height: _track,
                        child: ColoredBox(color: colors.border),
                      ),
                      Positioned(
                        left: (lowFirst ? a : b) + _dot / 2,
                        width: (b - a).abs(),
                        top: (_dot - _span) / 2,
                        height: _span,
                        child: ColoredBox(color: colors.textSecondary),
                      ),
                      dot(a, from),
                      dot(b, to),
                      // The lower value's label to its left, the higher's
                      // to its right, so they never sit on each other.
                      label(a, fromLabel, end: lowFirst),
                      label(b, toLabel, end: !lowFirst),
                    ],
                  ),
                );
              },
            ),
          ),
          const SizedBox(width: OrbitSpacing.sm),
          Text('${Score.max}', style: small),
        ],
      ),
    );
  }
}
