import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';
import 'package:orbit/presentation/core/extensions/context_x.dart';

/// A little sky for each welcome page: you in the middle with [icon],
/// rings around, and a few people on them, like the Map.
class WelcomeArt extends StatelessWidget {
  const WelcomeArt({required this.icon, required this.turn, super.key});

  final IconData icon;

  /// Turns the people around the rings, so each page looks a little
  /// different. In full turns.
  final double turn;

  static const double size = 200;
  static const double _centre = 64;
  static const double _iconSize = 32;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return SizedBox.square(
      dimension: size,
      child: CustomPaint(
        painter: _SkyPainter(
          ring: colors.border,
          tones: colors.avatarTones,
          turn: turn,
        ),
        child: Center(
          child: Container(
            width: _centre,
            height: _centre,
            decoration: BoxDecoration(
              color: colors.accent,
              shape: BoxShape.circle,
              boxShadow: [
                BoxShadow(
                  color: colors.accent.withValues(alpha: 0.35),
                  blurRadius: 24,
                ),
              ],
            ),
            child: Icon(icon, size: _iconSize, color: colors.onAccent),
          ),
        ),
      ),
    );
  }
}

class _SkyPainter extends CustomPainter {
  _SkyPainter({required this.ring, required this.tones, required this.turn});

  final Color ring;
  final List<Color> tones;
  final double turn;

  /// Ring radii as shares of half the size: close, middle, far.
  static const List<double> _rings = [0.5, 0.72, 0.94];

  /// People as (ring, angle in turns, radius): a few close, more far out.
  static const List<(int, double, double)> _people = [
    (0, 0.10, 7),
    (0, 0.62, 6),
    (1, 0.30, 6),
    (1, 0.82, 5),
    (1, 0.48, 5),
    (2, 0.05, 4),
    (2, 0.40, 4.5),
    (2, 0.70, 4),
  ];

  @override
  void paint(Canvas canvas, Size size) {
    final centre = size.center(Offset.zero);
    final half = size.shortestSide / 2;
    final ringPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1
      ..color = ring;
    for (final share in _rings) {
      canvas.drawCircle(centre, half * share, ringPaint);
    }
    for (final (index, (ringIndex, angle, radius)) in _people.indexed) {
      final theta = (angle + turn) * 2 * math.pi;
      final distance = half * _rings[ringIndex];
      canvas.drawCircle(
        centre + Offset(math.cos(theta), math.sin(theta)) * distance,
        radius,
        Paint()..color = tones[index % tones.length],
      );
    }
  }

  @override
  bool shouldRepaint(_SkyPainter old) =>
      old.ring != ring || old.turn != turn || old.tones != tones;
}
