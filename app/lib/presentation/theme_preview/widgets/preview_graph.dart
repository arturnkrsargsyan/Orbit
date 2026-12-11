import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';
import 'package:orbit/presentation/core/extensions/context_x.dart';
import 'package:orbit/presentation/core/theme/theme.dart';

/// A tiny static sketch of the Map: you in the centre, people around you.
class PreviewGraph extends StatelessWidget {
  const PreviewGraph({super.key});

  @override
  Widget build(BuildContext context) {
    return Card(
      child: SizedBox(
        height: 200,
        child: CustomPaint(
          painter: _GraphPainter(context.colors),
          size: Size.infinite,
        ),
      ),
    );
  }
}

class _GraphPainter extends CustomPainter {
  _GraphPainter(this.colors);

  final OrbitColors colors;

  // (angle in degrees, distance 0–1, mood score, size)
  static const _people = [
    (10.0, 0.55, 9, 10.0),
    (60.0, 0.8, 7, 7.0),
    (115.0, 0.5, 4, 9.0),
    (170.0, 0.85, 8, 6.0),
    (220.0, 0.6, 2, 8.0),
    (275.0, 0.75, 6, 7.0),
    (320.0, 0.45, 10, 11.0),
  ];

  static const _links = [(0, 6), (1, 3), (2, 4), (5, 6)];

  @override
  void paint(Canvas canvas, Size size) {
    final center = size.center(Offset.zero);
    final radius = math.min(size.width, size.height) / 2 - 16;
    final points = [
      for (final (angle, distance, _, _) in _people)
        center + Offset.fromDirection(angle * math.pi / 180, radius * distance),
    ];

    final orbit = Paint()
      ..style = PaintingStyle.stroke
      ..color = colors.border;
    canvas
      ..drawCircle(center, radius * 0.5, orbit)
      ..drawCircle(center, radius * 0.8, orbit);

    final link = Paint()
      ..color = colors.textSecondary.withValues(alpha: 0.35)
      ..strokeWidth = 1.2;
    for (final (a, b) in _links) {
      canvas.drawLine(points[a], points[b], link);
    }

    for (var i = 0; i < _people.length; i++) {
      final (_, _, score, dotSize) = _people[i];
      canvas.drawCircle(
        points[i],
        dotSize,
        Paint()..color = colors.mood(score),
      );
    }

    canvas
      ..drawCircle(center, 14, Paint()..color = colors.accent)
      ..drawCircle(center, 5, Paint()..color = colors.onAccent);
  }

  @override
  bool shouldRepaint(_GraphPainter oldDelegate) => oldDelegate.colors != colors;
}
