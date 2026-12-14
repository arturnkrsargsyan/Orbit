import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';
import 'package:orbit/presentation/map/widgets/map_camera.dart';
import 'package:orbit_core/orbit_core.dart';

/// What a tap on the map landed on.
sealed class MapHit {
  const MapHit();
}

final class MapHitPerson extends MapHit {
  const MapHitPerson(this.personId);

  final String personId;
}

final class MapHitLink extends MapHit {
  const MapHitLink(this.link);

  final Relation link;
}

/// Finds the dot or line under a tap. Dots win over lines: they're the
/// bigger, more wanted target.
abstract final class MapHitTest {
  /// A dot takes taps at least this far from its centre on screen, so a
  /// small dot far out still gets a finger-sized target (48 across).
  static const double touchRadius = 24;

  /// A line takes taps this close to it on screen.
  static const double lineTolerance = 12;

  /// Lines bend by this share of their length, so a line passing a dot
  /// reads as passing, not pointing at it. The painter draws the same
  /// bend.
  static const double lineBend = 0.12;

  /// Straight pieces a curved line is checked as: plenty for a gentle
  /// bend.
  static const int _lineSteps = 16;

  /// The control point of the curve from [from] to [to]: the middle,
  /// pushed a quarter turn sideways.
  static Offset bendOf(Offset from, Offset to) {
    final along = to - from;
    return from + along / 2 + Offset(along.dy, -along.dx) * lineBend;
  }

  /// [lineFilter] limits which lines take taps (Connections: only the
  /// focused person's).
  static MapHit? at(
    Offset point, {
    required PeopleMap map,
    required MapSpot Function(String personId) spotOf,
    required MapCamera camera,
    bool Function(Relation link)? lineFilter,
  }) {
    String? nearest;
    var nearestDistance = double.infinity;
    for (final person in map.people) {
      final spot = spotOf(person.id);
      final centre = camera.toScreen(Offset(spot.x, spot.y));
      final distance = (point - centre).distance;
      final reach = math.max(spot.radius * camera.zoom, touchRadius);
      if (distance <= reach && distance < nearestDistance) {
        nearest = person.id;
        nearestDistance = distance;
      }
    }
    if (nearest != null) return MapHitPerson(nearest);

    Relation? line;
    var lineDistance = lineTolerance;
    for (final link in map.links) {
      if (lineFilter != null && !lineFilter(link)) continue;
      final a = spotOf(link.fromPersonId);
      final b = spotOf(link.toPersonId);
      final distance = _toCurve(
        point,
        camera.toScreen(Offset(a.x, a.y)),
        camera.toScreen(Offset(b.x, b.y)),
      );
      if (distance <= lineDistance) {
        line = link;
        lineDistance = distance;
      }
    }
    return line == null ? null : MapHitLink(line);
  }

  static double _toCurve(Offset point, Offset from, Offset to) {
    final control = bendOf(from, to);
    var least = double.infinity;
    var previous = from;
    for (var step = 1; step <= _lineSteps; step++) {
      final t = step / _lineSteps;
      final u = 1 - t;
      final next = from * (u * u) + control * (2 * u * t) + to * (t * t);
      least = math.min(least, _toSegment(point, previous, next));
      previous = next;
    }
    return least;
  }

  static double _toSegment(Offset point, Offset a, Offset b) {
    final ab = b - a;
    final length2 = ab.dx * ab.dx + ab.dy * ab.dy;
    if (length2 == 0) return (point - a).distance;
    final ap = point - a;
    final t = ((ap.dx * ab.dx + ap.dy * ab.dy) / length2).clamp(0.0, 1.0);
    return (point - (a + ab * t)).distance;
  }
}
