import 'dart:ui' as ui;

import 'package:material_ui/material_ui.dart';
import 'package:orbit/presentation/map/widgets/map_areas.dart';
import 'package:orbit/presentation/map/widgets/map_camera.dart';
import 'package:orbit/presentation/map/widgets/map_group_names.dart';
import 'package:orbit/presentation/map/widgets/map_hit_test.dart';
import 'package:orbit/presentation/map/widgets/map_person_names.dart';
import 'package:orbit/presentation/map/widgets/map_photos.dart';
import 'package:orbit/presentation/map/widgets/map_selection.dart';
import 'package:orbit/presentation/map/widgets/map_stars.dart';
import 'package:orbit/presentation/map/widgets/map_style.dart';
import 'package:orbit/presentation/map/widgets/map_texts.dart';
import 'package:orbit_core/orbit_core.dart';

/// Draws the map as the camera sees it (vault: D037): the star field,
/// faint orbits, group areas, relation lines, you, the dots, first names
/// and group names, each on top of the last. With Connections on, everyone but the
/// focused person and those they're related to steps back; with a filter
/// on, everyone it leaves out does.
class MapPainter extends CustomPainter {
  MapPainter({
    required this.map,
    required this.layout,
    required this.spotOf,
    required this.camera,
    required this.style,
    required this.texts,
    required this.photos,
    required this.areas,
    required this.stars,
    required this.selection,
    required this.matching,
    required Listenable repaint,
  }) : super(repaint: repaint);

  /// Orbits drawn for these closeness values: every third keeps the sky
  /// readable; all ten would look like a target.
  static const List<int> orbitClosenesses = [10, 7, 4, 1];

  /// A thread, not a stroke: who knows whom at a glance, behind everyone.
  static const double _lineWidth = 0.7;

  /// A picked line, or the focused person's lines: wider, in the accent.
  static const double _litLineWidth = 2;

  /// Strength of everything Connections steps back: still there for
  /// your bearings, too faint to compete.
  static const double _dimmed = 0.15;

  /// Group areas while a filter is on: softer, so the people who match
  /// stand out, but kept for your bearings (who's in which circle).
  static const double _filteredAreas = 0.5;

  /// The ring round a picked dot: its width and the space inside it.
  static const double _ringWidth = 2;
  static const double _ringGap = 3;
  static const double _orbitWidth = 1;

  /// Round a photo, this share of the dot's radius stays in its colour:
  /// enough to tell who lifts you from who drains you at a glance.
  static const double _photoRing = 0.2;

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
  final MapPhotos photos;
  final MapAreas areas;
  final MapStars stars;
  final MapSelection selection;

  /// Who the filter lets stand out; null without a filter.
  final Set<String>? matching;

  /// Whether [personId] is drawn at full strength: in focus, if
  /// Connections is on, and matching, if a filter is.
  bool _stands(String personId, Set<String>? lit) =>
      (lit?.contains(personId) ?? true) &&
      (matching?.contains(personId) ?? true);

  @override
  void paint(Canvas canvas, Size size) {
    final zoom = camera.zoom;
    final dotZoom = camera.dotZoom;
    // Anything this far out of view may still reach into it.
    final visible = camera.visibleWorld.inflate(
      MapLayout.maxDotRadius * dotZoom / zoom,
    );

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
    final lit = selection.litIn(map);
    MapAreas.paint(
      canvas,
      size,
      onScreen,
      style,
      opacity: lit != null
          ? _dimmed
          : matching != null
          ? _filteredAreas
          : 1,
    );
    _paintLines(canvas, visible, lit);
    _paintYou(canvas);

    for (final person in map.people) {
      final spot = spotOf(person.id);
      if (!visible.contains(Offset(spot.x, spot.y))) continue;
      final centre = camera.toScreen(Offset(spot.x, spot.y));
      final radius = spot.radius * dotZoom;
      final isLit = _stands(person.id, lit);
      final dot = style.dotOf(person);
      canvas.drawCircle(
        centre,
        radius,
        Paint()..color = isLit ? dot : dot.withValues(alpha: dot.a * _dimmed),
      );
      // Stepped back, a dot is only a dot: a face or initials would be noise.
      if (isLit) {
        if (photos[person.id] case final photo?) {
          _paintPhoto(
            canvas,
            photo,
            Rect.fromCircle(center: centre, radius: radius * (1 - _photoRing)),
          );
        } else {
          _paintScaled(canvas, texts.initials[person.id]!, centre, dotZoom);
        }
      }
      if (person.id == selection.personId) {
        canvas.drawCircle(
          centre,
          radius + _ringGap + _ringWidth / 2,
          Paint()
            ..color = style.you
            ..style = PaintingStyle.stroke
            ..strokeWidth = _ringWidth,
        );
      }
    }

    // After every dot, so names stay on top of dots and lines. With
    // Connections on the focus is people, not groups.
    final pills = lit == null
        ? _placeGroupNames(size, onScreen)
        : const <String, Rect>{};
    _paintNames(canvas, size, lit, pills.values);
    _paintGroupNames(canvas, onScreen, pills);
  }

  /// [photo] as a circle in [window]. At full strength like the initials:
  /// only the circle around it fades with time (vault: D055).
  void _paintPhoto(Canvas canvas, ui.Image photo, Rect window) {
    canvas
      ..save()
      ..clipPath(Path()..addOval(window))
      ..drawImageRect(
        photo,
        Offset.zero & Size(photo.width.toDouble(), photo.height.toDouble()),
        window,
        Paint()..filterQuality = FilterQuality.medium,
      )
      ..restore();
  }

  /// First names under the dots that stand out and need one. Placed for
  /// everyone and not only for those in view, so panning never makes a name come or go.
  void _paintNames(
    Canvas canvas,
    Size size,
    Set<String>? lit,
    Iterable<Rect> pills,
  ) {
    // Connections or a filter: whoever still stands out was asked for.
    final isNarrowed = lit != null || matching != null;
    final candidates = [
      for (final person in map.people)
        if (_stands(person.id, lit) &&
            MapPersonNames.isNeeded(
              zoom: camera.zoom,
              hasPhoto: photos[person.id] != null,
              isSingledOut: isNarrowed || person.id == selection.personId,
            ))
          PersonNameCandidate(
            id: person.id,
            closeness: person.closeness,
            rect: _nameRect(person.id),
            isPicked: person.id == selection.personId,
          ),
    ];
    final shown = MapPersonNames.place(candidates);
    final screen = Offset.zero & size;
    for (final name in candidates) {
      if (!shown.contains(name.id) || !name.rect.overlaps(screen)) continue;
      // Half a name sticking out from under a group's pill helps nobody.
      if (pills.any(name.rect.overlaps)) continue;
      texts.names[name.id]!.paint(canvas, name.rect.topLeft);
    }
  }

  Rect _nameRect(String personId) {
    final spot = spotOf(personId);
    final text = texts.names[personId]!;
    final under =
        camera.toScreen(Offset(spot.x, spot.y)) +
        Offset(-text.width / 2, spot.radius * camera.dotZoom + _nameGap);
    return under & text.size;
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

  /// One path each for plain lines, stepped-back ones (an end faded by
  /// Connections or the filter) and lit ones: the focused person's and a
  /// picked line.
  void _paintLines(Canvas canvas, Rect visible, Set<String>? people) {
    final plain = Path();
    final faint = Path();
    final lit = Path();
    final focus = selection.focusId;
    for (final link in map.links) {
      final a = spotOf(link.fromPersonId);
      final b = spotOf(link.toPersonId);
      final bounds = Rect.fromPoints(Offset(a.x, a.y), Offset(b.x, b.y));
      if (!bounds.overlaps(visible)) continue;
      final from = camera.toScreen(Offset(a.x, a.y));
      final to = camera.toScreen(Offset(b.x, b.y));
      final bend = MapHitTest.bendOf(from, to);
      final isLit =
          link.id == selection.link?.id ||
          focus != null &&
              (link.fromPersonId == focus || link.toPersonId == focus);
      final path = isLit
          ? lit
          : _stands(link.fromPersonId, people) &&
                _stands(link.toPersonId, people)
          ? plain
          : faint;
      path
        ..moveTo(from.dx, from.dy)
        ..quadraticBezierTo(bend.dx, bend.dy, to.dx, to.dy);
    }
    final line = style.line;
    canvas
      ..drawPath(
        plain,
        Paint()
          ..color = line
          ..style = PaintingStyle.stroke
          ..strokeWidth = _lineWidth,
      )
      ..drawPath(
        faint,
        Paint()
          ..color = line.withValues(alpha: line.a * _dimmed)
          ..style = PaintingStyle.stroke
          ..strokeWidth = _lineWidth,
      )
      ..drawPath(
        lit,
        Paint()
          ..color = style.you
          ..style = PaintingStyle.stroke
          ..strokeWidth = _litLineWidth,
      );
  }

  void _paintYou(Canvas canvas) {
    final centre = camera.toScreen(Offset.zero);
    final radius = MapLayout.youRadius * camera.dotZoom;
    canvas.drawCircle(centre, radius, Paint()..color = style.you);
    _paintScaled(canvas, texts.you, centre, camera.dotZoom);
  }

  /// Group id → its pill, never overlapping: see [MapGroupNames].
  Map<String, Rect> _placeGroupNames(Size size, List<MapArea> onScreen) =>
      MapGroupNames.place([
        for (final area in onScreen)
          GroupNameCandidate(
            id: area.group.id,
            people: area.group.personIds.length,
            area: area.bounds,
            top: area.top,
            bottom: area.bottom,
            size: _pillPadding.inflateSize(texts.groups[area.group.id]!.size),
          ),
      ], size);

  /// Group names at every zoom, in their group's colour.
  void _paintGroupNames(
    Canvas canvas,
    List<MapArea> onScreen,
    Map<String, Rect> pills,
  ) {
    final tones = {for (final area in onScreen) area.group.id: area.tone};
    for (final MapEntry(key: id, value: pill) in pills.entries) {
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
      oldDelegate.photos != photos ||
      oldDelegate.areas != areas ||
      oldDelegate.selection != selection ||
      oldDelegate.matching != matching;
}
