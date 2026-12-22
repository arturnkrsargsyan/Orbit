import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

/// A small planet with a ring: the People tab (vault: D054). Material has
/// no such icon, so it's drawn in the weight of its outlined ones. Takes
/// its size and colour from the [IconTheme], like an [Icon].
class RingedPlanetIcon extends StatelessWidget {
  const RingedPlanetIcon({this.filled = false, super.key});

  /// The selected look, as with Material's outlined and filled pairs.
  final bool filled;

  /// Material's own size when no theme sets one.
  static const double _fallbackSize = 24;

  @override
  Widget build(BuildContext context) {
    final theme = IconTheme.of(context);
    return CustomPaint(
      size: Size.square(theme.size ?? _fallbackSize),
      painter: _RingedPlanetPainter(
        color: theme.color ?? DefaultTextStyle.of(context).style.color!,
        filled: filled,
      ),
    );
  }
}

class _RingedPlanetPainter extends CustomPainter {
  const _RingedPlanetPainter({required this.color, required this.filled});

  /// Everything as shares of the icon's side. The stroke is 2 of 24, like
  /// Material's outlined icons.
  static const double _stroke = 2 / 24;
  static const double _planetRadius = 0.3;
  static const double _ringWidth = 0.96;

  /// Flat enough for the planet's lower edge to show under the ring.
  static const double _ringHeight = 0.22;

  /// Clear space where the ring passes in front of the planet, so the two
  /// don't melt into one blob.
  static const double _gap = 1 / 24;

  /// Leaning like the planet on the app icon.
  static const double _tilt = -math.pi / 7;

  final Color color;
  final bool filled;

  @override
  void paint(Canvas canvas, Size size) {
    final side = size.shortestSide;
    final stroke = side * _stroke;
    final radius = side * _planetRadius;
    final ring = Rect.fromCenter(
      center: Offset.zero,
      width: side * _ringWidth - stroke,
      height: side * _ringHeight,
    );
    final line = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke
      ..strokeCap = StrokeCap.round;
    final clear = Paint()
      ..blendMode = BlendMode.clear
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke + 2 * side * _gap;

    // Its own layer, so clearing cuts into the planet and not into
    // whatever is under the icon.
    canvas
      ..saveLayer(Offset.zero & size, Paint())
      ..translate(size.width / 2, size.height / 2)
      ..rotate(_tilt)
      // The whole ring, then the planet over its far side.
      ..drawOval(ring, line)
      ..drawCircle(Offset.zero, radius, Paint()..blendMode = BlendMode.clear);
    if (filled) {
      canvas.drawCircle(Offset.zero, radius, Paint()..color = color);
    } else {
      canvas.drawCircle(Offset.zero, radius - stroke / 2, line);
    }
    // The near side passes in front. The gap is cut from the planet only,
    // or it would eat the ring's own ends.
    canvas
      ..save()
      ..clipPath(
        Path()..addOval(Rect.fromCircle(center: Offset.zero, radius: radius)),
      )
      ..drawArc(ring, 0, math.pi, false, clear)
      ..restore()
      ..drawArc(ring, 0, math.pi, false, line)
      ..restore();
  }

  @override
  bool shouldRepaint(_RingedPlanetPainter oldDelegate) =>
      oldDelegate.color != color || oldDelegate.filled != filled;
}
