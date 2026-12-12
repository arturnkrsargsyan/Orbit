import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';
import 'package:orbit/presentation/core/extensions/context_x.dart';
import 'package:orbit/presentation/core/theme/theme.dart';
import 'package:orbit_core/orbit_core.dart';

/// A person's initials on a soft tone picked from their name, inside a ring
/// that fills with closeness: 3 fills about a third, 10 closes it.
///
/// The ring shows "how much", in the accent colour, rather than a red-to-
/// green colour: low closeness isn't bad, and red-to-green means mood
/// (Stage 04 answers). Photos may replace the initials after the MVP; the
/// ring stays.
class PersonAvatar extends StatelessWidget {
  const PersonAvatar({
    required this.name,
    this.closeness,
    this.size = defaultSize,
    super.key,
  });

  /// List rows; the person page uses a larger one.
  static const double defaultSize = 48;

  final String name;

  /// No ring when null (e.g. a person picker that doesn't need it).
  final Score? closeness;

  /// The whole avatar, ring included.
  final double size;

  /// Ring thickness and the gap inside it, as a share of [size], so the
  /// ring keeps its proportions at every size (2.5 and 2 at the list size).
  static const double _ringShare = 0.052;
  static const double _gapShare = 0.042;

  /// Initials take this share of the inner circle's height.
  static const double _initialsShare = 0.4;

  /// "Anna Petrosyan" → "AP", "anna" → "A". The first and last word, so a
  /// middle name doesn't push out the surname.
  static String initialsOf(String name) {
    final words = name.trim().split(RegExp(r'\s+')).where((w) => w.isNotEmpty);
    if (words.isEmpty) return '?';
    final first = words.first.characters.first;
    final last = words.length > 1 ? words.last.characters.first : '';
    return (first + last).toUpperCase();
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final ring = size * _ringShare;
    final inset = closeness == null ? 0.0 : ring + size * _gapShare;
    final tone = colors.avatarTone(name);

    final circle = Container(
      margin: EdgeInsets.all(inset),
      alignment: Alignment.center,
      decoration: BoxDecoration(color: tone, shape: BoxShape.circle),
      child: Text(
        initialsOf(name),
        maxLines: 1,
        style: TextStyle(
          fontSize: (size - inset * 2) * _initialsShare,
          fontWeight: FontWeight.w600,
          color: ColorContrast.textOn(tone),
        ),
      ),
    );

    final score = closeness;
    return ExcludeSemantics(
      child: SizedBox.square(
        dimension: size,
        child: score == null
            ? circle
            : CustomPaint(
                painter: _ClosenessRingPainter(
                  share: score.value / Score.max,
                  thickness: ring,
                  track: colors.border,
                  fill: colors.accent,
                ),
                child: circle,
              ),
      ),
    );
  }
}

/// A faint full circle with an arc over it, starting at the top and going
/// clockwise for [share] of the way round.
class _ClosenessRingPainter extends CustomPainter {
  const _ClosenessRingPainter({
    required this.share,
    required this.thickness,
    required this.track,
    required this.fill,
  });

  final double share;
  final double thickness;
  final Color track;
  final Color fill;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    final ring = rect.deflate(thickness / 2);
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = thickness;
    canvas.drawOval(ring, paint..color = track);
    canvas.drawArc(
      ring,
      -math.pi / 2,
      2 * math.pi * share,
      false,
      paint
        ..color = fill
        // Round ends look soft on a part ring; a full ring needs none.
        ..strokeCap = share < 1 ? StrokeCap.round : StrokeCap.butt,
    );
  }

  @override
  bool shouldRepaint(_ClosenessRingPainter old) =>
      old.share != share ||
      old.thickness != thickness ||
      old.track != track ||
      old.fill != fill;
}
