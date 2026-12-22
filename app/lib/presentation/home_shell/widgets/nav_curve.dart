import 'package:material_ui/material_ui.dart';

/// The shape of [CurvedNavBar]'s top edge (vault: D054): like a planet's
/// horizon, highest in the middle.
abstract final class NavCurve {
  /// The bar at its highest, in the middle: 10 less than the bar it
  /// replaced.
  static const double height = 58;

  /// How much lower the edges are: a curve you notice, not a hill.
  static const double rise = 10;

  /// The bar at its lowest, at the edges: still a full tap target.
  static const double sideHeight = height - rise;

  /// How far the edge is above [sideHeight] at [t] across the bar (0–1).
  static double riseAt(double t) {
    final fromMiddle = 2 * t - 1;
    return rise * (1 - fromMiddle * fromMiddle);
  }
}

/// Paints the bar's panel, its hairline and the planet. The panel starts at
/// the arc's ends, so its middle reaches [NavCurve.rise] above the widget.
class NavCurvePainter extends CustomPainter {
  const NavCurvePainter({
    required this.panel,
    required this.line,
    required this.planet,
    required this.planetAt,
  });

  static const double _lineWidth = 1;

  /// Small enough to read as a marker on the line, big enough to be round.
  static const double _planetRadius = 3.5;

  /// A gap in the hairline around the planet, in the panel's colour.
  static const double _planetGap = 2.5;

  final Color panel;
  final Color line;
  final Color planet;

  /// Where the planet is across the bar, 0–1.
  final double planetAt;

  @override
  void paint(Canvas canvas, Size size) {
    // A quadratic curve is exactly [NavCurve.riseAt]'s parabola: its
    // control point sits twice as high as the curve gets.
    final top = Path()
      ..moveTo(0, 0)
      ..quadraticBezierTo(size.width / 2, -2 * NavCurve.rise, size.width, 0);
    final body = Path.from(top)
      ..lineTo(size.width, size.height)
      ..lineTo(0, size.height)
      ..close();
    final centre = Offset(size.width * planetAt, -NavCurve.riseAt(planetAt));
    canvas
      ..drawPath(body, Paint()..color = panel)
      ..drawPath(
        top,
        Paint()
          ..color = line
          ..style = PaintingStyle.stroke
          ..strokeWidth = _lineWidth,
      )
      ..drawCircle(centre, _planetRadius + _planetGap, Paint()..color = panel)
      ..drawCircle(centre, _planetRadius, Paint()..color = planet);
  }

  @override
  bool shouldRepaint(NavCurvePainter oldDelegate) =>
      oldDelegate.panel != panel ||
      oldDelegate.line != line ||
      oldDelegate.planet != planet ||
      oldDelegate.planetAt != planetAt;
}
