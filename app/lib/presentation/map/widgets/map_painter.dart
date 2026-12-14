import 'package:material_ui/material_ui.dart';
import 'package:orbit/presentation/map/widgets/map_areas.dart';
import 'package:orbit/presentation/map/widgets/map_camera.dart';
import 'package:orbit/presentation/map/widgets/map_group_names.dart';
import 'package:orbit/presentation/map/widgets/map_stars.dart';
import 'package:orbit/presentation/map/widgets/map_style.dart';
import 'package:orbit/presentation/map/widgets/map_texts.dart';
import 'package:orbit_core/orbit_core.dart';

/// Draws the map as the camera sees it (vault: D037): the star field,
/// faint orbits, group areas, relation lines, you, the dots, and the
/// labels each zoom level shows.
class MapPainter extends CustomPainter {
  MapPainter({
    required this.map,
    required this.layout,
    required this.spotOf,
    required this.camera,
    required this.style,
    required this.texts,
    required this.areas,
    required this.stars,
    required Listenable repaint,
  }) : super(repaint: repaint);

  /// Orbits drawn for these closeness values: every third keeps the sky
  /// readable; all ten would look like a target.
  static const List<int> orbitClosenesses = [10, 7, 4, 1];

  /// Initials show once a dot is at least this big on screen; smaller,
  /// two letters can't be read.
  static const double initialsMinRadius = 9;

  /// Full names show from this zoom in; further out they'd overlap.
  static const double namesZoom = 1.4;

  /// Lines bend by this share of their length, so a line passing a dot
  /// reads as passing, not pointing at it.
  static const double _lineBend = 0.12;

  static const double _lineWidth = 1;
  static const double _orbitWidth = 1;

  /// Space between a dot and its name.
  static const double _nameGap = 4;

  /// Room around a group name inside its pill.
  static const EdgeInsets _pillPadding = EdgeInsets.symmetric(
    horizontal: 8,
    vertical: 3,
  );

  final PeopleMap map;
  final MapLayout layout;

  /// Where a person's dot is now: moves smoothly when the layout changes.
  final MapSpot Function(String personId) spotOf;
  final MapCamera camera;
  final MapStyle style;
  final MapTexts texts;
  final MapAreas areas;
  final MapStars stars;

  @override
  void paint(Canvas canvas, Size size) {
    final zoom = camera.zoom;
    // Anything this far out of view may still reach into it.
    final visible = camera.visibleWorld.inflate(MapLayout.maxDotRadius);

    stars.paint(
      canvas,
      size,
      -camera.centre * zoom * MapStars.parallax,
      style.star,
    );
    _paintOrbits(canvas);
    final onScreen = areas.onScreen(
      spotOf: spotOf,
      camera: camera,
      style: style,
      visible: visible,
    );
    MapAreas.paint(canvas, size, onScreen, style);
    _paintLines(canvas, visible);
    _paintYou(canvas);

    final showNames = zoom >= namesZoom;
    for (final person in map.people) {
      final spot = spotOf(person.id);
      if (!visible.contains(Offset(spot.x, spot.y))) continue;
      final centre = camera.toScreen(Offset(spot.x, spot.y));
      final radius = spot.radius * zoom;
      canvas.drawCircle(centre, radius, Paint()..color = style.dotOf(person));
      if (radius >= initialsMinRadius) {
        _paintScaled(canvas, texts.initials[person.id]!, centre, zoom);
      }
      if (showNames) {
        final name = texts.names[person.id]!;
        name.paint(canvas, centre + Offset(-name.width / 2, radius + _nameGap));
      }
    }

    // Last, so names stay on top of dots and lines.
    _paintGroupNames(canvas, size, onScreen);
  }

  void _paintOrbits(Canvas canvas) {
    final paint = Paint()
      ..color = style.orbit
      ..style = PaintingStyle.stroke
      ..strokeWidth = _orbitWidth;
    final you = camera.toScreen(Offset.zero);
    for (final closeness in orbitClosenesses) {
      canvas.drawCircle(
        you,
        MapLayout.distanceFor(closeness) * camera.zoom,
        paint,
      );
    }
  }

  void _paintLines(Canvas canvas, Rect visible) {
    final path = Path();
    for (final link in map.links) {
      final a = spotOf(link.fromPersonId);
      final b = spotOf(link.toPersonId);
      final bounds = Rect.fromPoints(Offset(a.x, a.y), Offset(b.x, b.y));
      if (!bounds.overlaps(visible)) continue;
      final from = camera.toScreen(Offset(a.x, a.y));
      final to = camera.toScreen(Offset(b.x, b.y));
      final along = to - from;
      final middle = from + along / 2;
      // Bend sideways: a quarter turn of the line's direction.
      final bend = Offset(along.dy, -along.dx) * _lineBend;
      path
        ..moveTo(from.dx, from.dy)
        ..quadraticBezierTo(
          middle.dx + bend.dx,
          middle.dy + bend.dy,
          to.dx,
          to.dy,
        );
    }
    canvas.drawPath(
      path,
      Paint()
        ..color = style.line
        ..style = PaintingStyle.stroke
        ..strokeWidth = _lineWidth,
    );
  }

  void _paintYou(Canvas canvas) {
    final centre = camera.toScreen(Offset.zero);
    final radius = MapLayout.youRadius * camera.zoom;
    canvas.drawCircle(centre, radius, Paint()..color = style.you);
    if (radius >= initialsMinRadius) {
      _paintScaled(canvas, texts.you, centre, camera.zoom);
    }
  }

  /// Group names at every zoom, in their group's colour, never
  /// overlapping: see [MapGroupNames].
  void _paintGroupNames(Canvas canvas, Size size, List<MapArea> onScreen) {
    final tones = {for (final area in onScreen) area.group.id: area.tone};
    final candidates = [
      for (final area in onScreen)
        GroupNameCandidate(
          id: area.group.id,
          people: area.group.personIds.length,
          area: area.bounds,
          top: area.top,
          bottom: area.bottom,
          size: _pillPadding.inflateSize(texts.groups[area.group.id]!.size),
        ),
    ];
    for (final MapEntry(key: id, value: pill) in MapGroupNames.place(
      candidates,
      size,
    ).entries) {
      final tone = tones[id]!;
      final rounded = RRect.fromRectAndRadius(
        pill,
        Radius.circular(pill.height / 2),
      );
      canvas
        ..drawRRect(rounded, Paint()..color = style.pillOf(tone))
        ..drawRRect(
          rounded,
          Paint()
            ..color = tone
            ..style = PaintingStyle.stroke,
        );
      texts.groups[id]!.paint(canvas, pill.topLeft + _pillPadding.topLeft);
    }
  }

  /// Paints [text] laid out at map size, centred on [centre] at [zoom].
  void _paintScaled(
    Canvas canvas,
    TextPainter text,
    Offset centre,
    double zoom,
  ) {
    canvas
      ..save()
      ..translate(centre.dx, centre.dy)
      ..scale(zoom);
    text.paint(canvas, Offset(-text.width / 2, -text.height / 2));
    canvas.restore();
  }

  @override
  bool shouldRepaint(MapPainter oldDelegate) =>
      oldDelegate.map != map ||
      oldDelegate.layout != layout ||
      oldDelegate.style != style ||
      oldDelegate.texts != texts ||
      oldDelegate.areas != areas;
}
