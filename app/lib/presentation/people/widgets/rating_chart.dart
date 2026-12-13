import 'package:material_ui/material_ui.dart';
import 'package:orbit/presentation/core/extensions/context_x.dart';
import 'package:orbit/presentation/core/theme/theme.dart';
import 'package:orbit_core/orbit_core.dart';

/// Ratings over time: a dot per rating in its mood colour, and a calm line
/// through the running average. Hand-drawn like the day strip, no chart
/// package.
class RatingChart extends StatelessWidget {
  const RatingChart({
    required this.ratings,
    required this.smoothed,
    required this.from,
    required this.to,
    required this.semanticsLabel,
    super.key,
  });

  /// Oldest first.
  final List<(DateTime utc, Score score)> ratings;

  /// One value per rating: the line's height at that rating.
  final List<double> smoothed;

  /// The time the chart spans, left to right.
  final DateTime from;
  final DateTime to;

  /// What the chart says, for screen readers.
  final String semanticsLabel;

  /// Tall enough to tell 6 from 7, short enough to stay a summary.
  static const double height = 120;

  /// Room for the "10" and "1" labels on the left.
  static const double _labelsWidth = 24;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final labelStyle = context.text.labelSmall?.copyWith(
      color: colors.textSecondary,
    );
    return Semantics(
      label: semanticsLabel,
      excludeSemantics: true,
      child: SizedBox(
        height: height,
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            SizedBox(
              width: _labelsWidth,
              child: Column(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text('${Score.max}', style: labelStyle),
                  Text('${Score.min}', style: labelStyle),
                ],
              ),
            ),
            const SizedBox(width: OrbitSpacing.xs),
            Expanded(
              child: CustomPaint(
                painter: _RatingPainter(
                  ratings: ratings,
                  smoothed: smoothed,
                  from: from,
                  to: to,
                  colors: colors,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _RatingPainter extends CustomPainter {
  _RatingPainter({
    required this.ratings,
    required this.smoothed,
    required this.from,
    required this.to,
    required this.colors,
  });

  final List<(DateTime, Score)> ratings;
  final List<double> smoothed;
  final DateTime from;
  final DateTime to;
  final OrbitColors colors;

  static const double _dotRadius = 4;

  /// Keeps dots at the edges whole.
  static const double _inset = _dotRadius + 1;

  @override
  void paint(Canvas canvas, Size size) {
    final width = size.width - 2 * _inset;
    final height = size.height - 2 * _inset;
    final span = to.difference(from).inMinutes;

    double x(DateTime at) => span <= 0
        ? size.width / 2
        : _inset + width * at.difference(from).inMinutes / span;
    double y(double value) =>
        _inset + height * (Score.max - value) / (Score.max - Score.min);

    // Faint lines at the top, middle and bottom of the scale.
    final grid = Paint()
      ..color = colors.border
      ..strokeWidth = 1;
    for (final value in [Score.max, 5.5, Score.min]) {
      final at = y(value.toDouble());
      canvas.drawLine(Offset(0, at), Offset(size.width, at), grid);
    }

    if (ratings.length > 1) {
      final path = Path();
      for (var i = 0; i < ratings.length; i++) {
        final point = Offset(x(ratings[i].$1), y(smoothed[i]));
        i == 0
            ? path.moveTo(point.dx, point.dy)
            : path.lineTo(point.dx, point.dy);
      }
      canvas.drawPath(
        path,
        Paint()
          ..color = colors.textSecondary
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2
          ..strokeJoin = StrokeJoin.round
          ..strokeCap = StrokeCap.round,
      );
    }

    for (final (at, score) in ratings) {
      canvas.drawCircle(
        Offset(x(at), y(score.value.toDouble())),
        _dotRadius,
        Paint()..color = colors.mood(score.value),
      );
    }
  }

  @override
  bool shouldRepaint(_RatingPainter old) =>
      old.ratings != ratings ||
      old.smoothed != smoothed ||
      old.from != from ||
      old.to != to ||
      old.colors != colors;
}
