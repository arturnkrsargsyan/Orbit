import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';
import 'package:orbit/presentation/map/widgets/map_camera.dart';
import 'package:orbit/presentation/map/widgets/map_style.dart';
import 'package:orbit_core/orbit_core.dart';

/// One group's area as it sits on screen this frame: a circle round each
/// dot, joined by bands between related or nearby members, so the area
/// follows the group's shape (a chain stays a chain).
@immutable
class MapArea {
  const MapArea({
    required this.group,
    required this.tone,
    required this.circles,
    required this.bands,
    required this.bounds,
    required this.top,
    required this.bottom,
  });

  final MapGroup group;
  final Color tone;

  /// Centre and radius on screen.
  final List<(Offset, double)> circles;

  /// Two ends and the half width on screen.
  final List<(Offset, Offset, double)> bands;
  final Rect bounds;

  /// The area's highest and lowest points on screen, where its name pill
  /// sits.
  final Offset top;
  final Offset bottom;
}

/// The soft areas behind groups (vault: D037): a faint wash of the
/// group's colour with a clearer edge. Who is in which group and which
/// members are related is worked out once per map; where they are, every
/// frame.
final class MapAreas {
  MapAreas(PeopleMap map) : _groups = map.groups {
    final groupOf = {
      for (final group in map.groups)
        for (final id in group.personIds) id: group.id,
    };
    for (final link in map.links) {
      final group = groupOf[link.fromPersonId];
      if (group != null && group == groupOf[link.toPersonId]) {
        (_linked[group] ??= {}).add(
          _pairKey(link.fromPersonId, link.toPersonId),
        );
      }
    }
  }

  /// Members this close (centre to centre) get a band even when they're
  /// not related, so the area has no notches between neighbours.
  static const double _bandReach = MapLayout.linkLength * 1.5;

  /// The edge's width on screen.
  static const double edgeWidth = 1.5;

  final List<MapGroup> _groups;

  /// Group id → its related member pairs.
  final Map<String, Set<String>> _linked = {};

  static String _pairKey(String a, String b) =>
      a.compareTo(b) < 0 ? '$a|$b' : '$b|$a';

  /// The areas that reach into [visible] (map units), placed on screen.
  List<MapArea> onScreen({
    required MapSpot Function(String personId) spotOf,
    required MapCamera camera,
    required MapStyle style,
    required Rect visible,
  }) {
    final zoom = camera.zoom;
    final areas = <MapArea>[];
    for (final group in _groups) {
      final spots = [for (final id in group.personIds) spotOf(id)];
      var world = Rect.zero;
      for (final (i, spot) in spots.indexed) {
        final reach = Rect.fromCircle(
          center: Offset(spot.x, spot.y),
          radius: spot.radius + MapLayout.areaPadding,
        );
        world = i == 0 ? reach : world.expandToInclude(reach);
      }
      if (!world.overlaps(visible)) continue;

      final circles = <(Offset, double)>[];
      var top = Offset.infinite;
      var bottom = const Offset(0, double.negativeInfinity);
      for (final spot in spots) {
        final centre = camera.toScreen(Offset(spot.x, spot.y));
        final radius = (spot.radius + MapLayout.areaPadding) * zoom;
        circles.add((centre, radius));
        if (centre.dy - radius < top.dy) top = centre - Offset(0, radius);
        if (centre.dy + radius > bottom.dy) {
          bottom = centre + Offset(0, radius);
        }
      }

      final linked = _linked[group.id] ?? const {};
      final bands = <(Offset, Offset, double)>[];
      for (var i = 0; i < spots.length; i++) {
        for (var j = i + 1; j < spots.length; j++) {
          final a = spots[i];
          final b = spots[j];
          final related = linked.contains(
            _pairKey(group.personIds[i], group.personIds[j]),
          );
          if (!related && a.distanceTo(b) > _bandReach) continue;
          bands.add((
            circles[i].$1,
            circles[j].$1,
            // As wide as the smaller circle, so the band never bulges
            // past either end.
            math.min(circles[i].$2, circles[j].$2),
          ));
        }
      }

      areas.add(
        MapArea(
          group: group,
          tone: style.toneOf(group.id),
          circles: circles,
          bands: bands,
          bounds: Rect.fromPoints(
            camera.toScreen(world.topLeft),
            camera.toScreen(world.bottomRight),
          ),
          top: top,
          bottom: bottom,
        ),
      );
    }
    return areas;
  }

  /// Paints [areas] as one layer, at [opacity]. Inside it every shape replaces what's
  /// under it instead of blending, so where circles and bands overlap
  /// the wash stays even: edges first, a little wider, then the wash on
  /// top leaves only the rim of each edge showing.
  static void paint(
    Canvas canvas,
    Size size,
    List<MapArea> areas,
    MapStyle style, {
    double opacity = 1,
  }) {
    if (areas.isEmpty) return;
    canvas.saveLayer(
      Offset.zero & size,
      Paint()..color = Color.fromRGBO(0, 0, 0, opacity),
    );
    for (final edge in [true, false]) {
      final grow = edge ? edgeWidth : 0.0;
      for (final area in areas) {
        final color = edge
            ? style.areaEdge(area.tone)
            : style.areaFill(area.tone);
        final fill = Paint()
          ..blendMode = BlendMode.src
          ..color = color;
        final band = Paint()
          ..blendMode = BlendMode.src
          ..color = color
          ..style = PaintingStyle.stroke
          ..strokeCap = StrokeCap.round;
        for (final (centre, radius) in area.circles) {
          canvas.drawCircle(centre, radius + grow, fill);
        }
        for (final (from, to, half) in area.bands) {
          canvas.drawLine(from, to, band..strokeWidth = (half + grow) * 2);
        }
      }
    }
    canvas.restore();
  }
}
