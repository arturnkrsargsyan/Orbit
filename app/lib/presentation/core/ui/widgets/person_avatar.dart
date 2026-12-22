import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';
import 'package:orbit/presentation/core/extensions/context_x.dart';
import 'package:orbit/presentation/core/theme/theme.dart';
import 'package:orbit/presentation/core/ui/photos/person_photos.dart';
import 'package:orbit_core/orbit_core.dart';

/// A person's photo (vault: D059), or their initials on a soft tone picked
/// from their name, inside a ring that fills with closeness: 3 fills about
/// a third, 10 closes it.
///
/// The ring shows "how much", in the accent colour, rather than a mood
/// colour: low closeness isn't bad, and the mood scale means mood
/// (Stage 04 answers).
class PersonAvatar extends StatelessWidget {
  const PersonAvatar({
    required this.name,
    this.personId,
    this.photo,
    this.closeness,
    this.size = defaultSize,
    super.key,
  });

  /// List rows; the person page uses a larger one.
  static const double defaultSize = 48;

  final String name;

  /// Whose saved photo to show, if they have one.
  final String? personId;

  /// Shown instead of the saved one: a photo just chosen in the form.
  final ImageProvider? photo;

  /// No ring when null (e.g. a person picker that doesn't need it).
  final Score? closeness;

  /// The whole avatar, ring included.
  final double size;

  /// Ring thickness and the gap inside it, as a share of [size], so the
  /// ring keeps its proportions at every size (2.5 and 2 at the list size).
  static const double _ringShare = 0.052;
  static const double _gapShare = 0.042;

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
    final diameter = size - inset * 2;
    final initials = _InitialsCircle(name: name, diameter: diameter);
    final personId = this.personId;
    final photo =
        this.photo ??
        (personId == null ? null : PersonPhotos.of(context, personId));

    final circle = Padding(
      padding: EdgeInsets.all(inset),
      child: photo == null
          ? initials
          : _PhotoCircle(photo: photo, diameter: diameter, instead: initials),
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

class _InitialsCircle extends StatelessWidget {
  const _InitialsCircle({required this.name, required this.diameter});

  final String name;
  final double diameter;

  /// Initials take this share of the circle's height.
  static const double _initialsShare = 0.4;

  @override
  Widget build(BuildContext context) {
    final tone = context.colors.avatarTone(name);
    return Container(
      alignment: Alignment.center,
      decoration: BoxDecoration(color: tone, shape: BoxShape.circle),
      child: Text(
        PersonAvatar.initialsOf(name),
        maxLines: 1,
        style: TextStyle(
          fontSize: diameter * _initialsShare,
          fontWeight: FontWeight.w600,
          color: ColorContrast.textOn(tone),
        ),
      ),
    );
  }
}

class _PhotoCircle extends StatelessWidget {
  const _PhotoCircle({
    required this.photo,
    required this.diameter,
    required this.instead,
  });

  final ImageProvider photo;
  final double diameter;

  /// Shown until the photo is there, and if it can't be read.
  final Widget instead;

  @override
  Widget build(BuildContext context) {
    // Decoded at the size it shows: a list of faces stays light.
    final pixels = (diameter * MediaQuery.devicePixelRatioOf(context)).ceil();
    return ClipOval(
      child: Image(
        image: ResizeImage(
          photo,
          width: pixels,
          height: pixels,
          policy: ResizeImagePolicy.fit,
        ),
        width: diameter,
        height: diameter,
        fit: BoxFit.cover,
        // A changed photo takes over from the old one without a blink.
        gaplessPlayback: true,
        frameBuilder: (_, child, frame, _) => frame == null ? instead : child,
        errorBuilder: (_, _, _) => instead,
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
