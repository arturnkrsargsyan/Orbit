import 'dart:math' as math;
import 'dart:typed_data';

import 'package:orbit_core/src/domain/core/value_objects/score.dart';
import 'package:orbit_core/src/domain/map/people_map.dart';

/// A circle on the map, in map units (one unit is one logical pixel at
/// zoom 1). You are at (0, 0).
final class MapSpot {
  const MapSpot({required this.x, required this.y, required this.radius});

  final double x;
  final double y;
  final double radius;

  double distanceTo(MapSpot other) =>
      math.sqrt(math.pow(x - other.x, 2) + math.pow(y - other.y, 2));

  @override
  String toString() =>
      'MapSpot(${x.toStringAsFixed(1)}, ${y.toStringAsFixed(1)}, '
      'r ${radius.toStringAsFixed(1)})';
}

/// Where everyone sits on the map (vault: D037 People map as a sky).
///
/// Distance from you follows closeness. A group is an island at its
/// average closeness, tilted so the people you're closer to sit on the
/// side facing you. Groups keep clear of each other so each one's area
/// reads on its own; nobody overlaps. Someone outside any island who is
/// related to a member leans toward them, staying outside (vault: D048).
/// Starting points come from hashes of the ids, so the same map always
/// lays out the same way, and adding someone mostly moves only their
/// neighbours. Pure and a little heavy (a few hundred rounds over every
/// pair): run it off the UI thread.
final class MapLayout {
  MapLayout._({required this.spots, required this.groups});

  factory MapLayout.of(PeopleMap map) => _Simulation(map).run();

  /// Your dot in the centre.
  static const double youRadius = 26;

  /// Dot radius for the least and the most often met. The smallest still
  /// fits two initials; the biggest stays under twice that so a busy
  /// person doesn't crowd their neighbours.
  static const double minDotRadius = 16;
  static const double maxDotRadius = 28;

  /// How far closeness 10 sits from you: clear of your dot with room for
  /// a dot of its own.
  static const double innerDistance = 120;

  /// How much further each step down in closeness sits. Wide enough that
  /// neighbouring closeness values read as separate orbits.
  static const double ringStep = 50;

  /// The least space between two dots: room for the first name under each
  /// (about 20 with its gap), and two of the smallest dots far enough
  /// apart for names of eight or nine letters side by side.
  static const double dotGap = 30;

  /// How far apart related people like to sit: close enough to read as
  /// together, far enough for the line between them to show.
  static const double linkLength = 90;

  /// How far a group's area reaches past its dots: far enough for the
  /// lowest dot's name to end inside it.
  static const double areaPadding = 22;

  /// The least clear space between a group's area and anything outside
  /// it: wider than [dotGap], so groups read apart at a glance.
  static const double groupGap = 24;

  static const int _bits32 = 0xffffffff;

  /// Person id → their dot.
  final Map<String, MapSpot> spots;

  /// Group id → its centre and how far its dots reach, for the group's
  /// name.
  final Map<String, MapSpot> groups;

  /// The orbit closeness [closeness] sits on; fractional for groups.
  static double distanceFor(num closeness) =>
      innerDistance + (Score.max - closeness) * ringStep;

  /// A dot's radius for [MapPerson.size] (0–1).
  static double radiusFor(double size) =>
      minDotRadius + size * (maxDotRadius - minDotRadius);

  /// A stable angle for [key], the same on every run and device (Dart's
  /// own string hash isn't promised to be).
  static double angleOf(String key) {
    // FNV-1a, 32 bits.
    var hash = 0x811c9dc5;
    for (final unit in key.codeUnits) {
      hash = ((hash ^ unit) * 0x01000193) & _bits32;
    }
    // FNV alone leaves ids that differ only at the end ("p1", "p2") in a
    // narrow band of angles; MurmurHash3's finish mixes every bit.
    hash ^= hash >> 16;
    hash = (hash * 0x85ebca6b) & _bits32;
    hash ^= hash >> 13;
    hash = (hash * 0xc2b2ae35) & _bits32;
    hash ^= hash >> 16;
    return hash / (_bits32 + 1) * 2 * math.pi;
  }
}

/// A fixed number of rounds of gentle pushes and pulls. No randomness:
/// the same input runs the same way.
final class _Simulation {
  _Simulation(this._map)
    : _n = _map.people.length,
      _x = Float64List(_map.people.length),
      _y = Float64List(_map.people.length),
      _r = Float64List(_map.people.length),
      _target = Float64List(_map.people.length),
      _groupOf = Int32List(_map.people.length)
        ..fillRange(0, _map.people.length, _noGroup);

  /// Enough rounds for 200 people to settle; each is cheap.
  static const int _rounds = 300;

  /// Rounds at the end that only push overlapping dots apart, so the
  /// pulls can't leave any overlap behind.
  static const int _settleRounds = 40;

  /// Shares of the gap each pull closes per round. Small, so the pulls
  /// balance each other instead of overshooting.
  static const double _springPull = 0.05;
  static const double _groupPull = 0.02;
  static const double _orbitPull = 0.05;

  /// Each group member's pull toward their own orbit: weaker than the
  /// group's hold, so the island only tilts and never comes apart.
  static const double _tiltPull = 0.01;

  static const int _noGroup = -1;

  final PeopleMap _map;
  final int _n;
  final Float64List _x;
  final Float64List _y;
  final Float64List _r;

  /// Each person's own distance from you: where a loner sits and where a
  /// group member leans.
  final Float64List _target;
  final Int32List _groupOf;
  final List<List<int>> _members = [];
  final List<double> _groupTargets = [];
  final List<(int, int)> _springs = [];

  /// (loner, member): someone outside any island related to a member.
  final List<(int, int)> _leans = [];

  MapLayout run() {
    _place();
    for (var round = 0; round < _rounds; round++) {
      _pullLinked();
      _pullLeaning();
      _pullGroups();
      _pullToOrbits();
      _pushApart();
    }
    for (var round = 0; round < _settleRounds; round++) {
      _pushApart();
    }
    return MapLayout._(
      spots: {
        for (var i = 0; i < _n; i++)
          _map.people[i].id: MapSpot(x: _x[i], y: _y[i], radius: _r[i]),
      },
      groups: {
        for (var g = 0; g < _members.length; g++)
          _map.groups[g].id: _groupSpot(_members[g]),
      },
    );
  }

  void _place() {
    final index = <String, int>{
      for (var i = 0; i < _n; i++) _map.people[i].id: i,
    };
    for (var i = 0; i < _n; i++) {
      final person = _map.people[i];
      _r[i] = MapLayout.radiusFor(person.size);
      _target[i] = MapLayout.distanceFor(person.closeness);
      _at(i, MapLayout.angleOf(person.id), _target[i]);
    }
    for (final group in _map.groups) {
      final members = [for (final id in group.personIds) index[id]!];
      final g = _members.length;
      _members.add(members);
      final closeness =
          members.fold(0, (sum, i) => sum + _map.people[i].closeness) /
          members.length;
      final distance = MapLayout.distanceFor(closeness);
      _groupTargets.add(distance);
      final angle = MapLayout.angleOf(group.id);
      final cx = math.cos(angle) * distance;
      final cy = math.sin(angle) * distance;
      for (final i in members) {
        _groupOf[i] = g;
        final around = MapLayout.angleOf(_map.people[i].id);
        _x[i] = cx + math.cos(around) * MapLayout.linkLength;
        _y[i] = cy + math.sin(around) * MapLayout.linkLength;
      }
    }
    for (final link in _map.links) {
      final a = index[link.fromPersonId]!;
      final b = index[link.toPersonId]!;
      // Links across groups are drawn but don't pull: that's what keeps
      // the groups apart.
      if (_groupOf[a] != _noGroup && _groupOf[a] == _groupOf[b]) {
        _springs.add((a, b));
      } else if (_groupOf[a] == _noGroup && _groupOf[b] != _noGroup) {
        _leans.add((a, b));
      } else if (_groupOf[b] == _noGroup && _groupOf[a] != _noGroup) {
        _leans.add((b, a));
      }
    }
  }

  void _at(int i, double angle, double distance) {
    _x[i] = math.cos(angle) * distance;
    _y[i] = math.sin(angle) * distance;
  }

  void _pullLinked() {
    for (final (a, b) in _springs) {
      final dx = _x[b] - _x[a];
      final dy = _y[b] - _y[a];
      final d = math.sqrt(dx * dx + dy * dy);
      if (d == 0) continue;
      final move = (d - MapLayout.linkLength) * _springPull / d;
      _x[a] += dx * move;
      _y[a] += dy * move;
      _x[b] -= dx * move;
      _y[b] -= dy * move;
    }
  }

  /// Moves only the loner, so a member is never pulled out of their
  /// island; keeping outside its area is left to [_pushApart].
  void _pullLeaning() {
    for (final (loner, member) in _leans) {
      final dx = _x[member] - _x[loner];
      final dy = _y[member] - _y[loner];
      final d = math.sqrt(dx * dx + dy * dy);
      if (d == 0) continue;
      final move = (d - MapLayout.linkLength) * _springPull / d;
      _x[loner] += dx * move;
      _y[loner] += dy * move;
    }
  }

  void _pullGroups() {
    for (var g = 0; g < _members.length; g++) {
      final members = _members[g];
      final (cx, cy) = _centre(members);
      for (final i in members) {
        _x[i] += (cx - _x[i]) * _groupPull;
        _y[i] += (cy - _y[i]) * _groupPull;
      }
      // The whole group moves toward its orbit together, keeping its
      // shape.
      final d = math.sqrt(cx * cx + cy * cy);
      if (d == 0) continue;
      final move = (_groupTargets[g] - d) * _orbitPull / d;
      for (final i in members) {
        _x[i] += cx * move;
        _y[i] += cy * move;
      }
    }
  }

  void _pullToOrbits() {
    for (var i = 0; i < _n; i++) {
      final d = math.sqrt(_x[i] * _x[i] + _y[i] * _y[i]);
      if (d == 0) continue;
      final pull = _groupOf[i] == _noGroup ? _orbitPull : _tiltPull;
      final move = (_target[i] - d) * pull / d;
      _x[i] += _x[i] * move;
      _y[i] += _y[i] * move;
    }
  }

  void _pushApart() {
    for (var i = 0; i < _n; i++) {
      for (var j = i + 1; j < _n; j++) {
        var dx = _x[j] - _x[i];
        var dy = _y[j] - _y[i];
        final least = _r[i] + _r[j] + _gapBetween(i, j);
        if (dx.abs() >= least || dy.abs() >= least) continue;
        var d = math.sqrt(dx * dx + dy * dy);
        if (d >= least) continue;
        if (d == 0) {
          // Same spot: split them along a direction fixed by the pair.
          dx = math.cos(i + j.toDouble());
          dy = math.sin(i + j.toDouble());
          d = 1;
        }
        final move = (least - d) / 2 / d;
        _x[i] -= dx * move;
        _y[i] -= dy * move;
        _x[j] += dx * move;
        _y[j] += dy * move;
      }
      // Nobody sits on you, nor does a group's area.
      final d = math.sqrt(_x[i] * _x[i] + _y[i] * _y[i]);
      final least =
          MapLayout.youRadius +
          _r[i] +
          MapLayout.dotGap +
          (_groupOf[i] == _noGroup ? 0 : MapLayout.areaPadding);
      if (d < least) {
        if (d == 0) {
          _at(i, MapLayout.angleOf(_map.people[i].id), least);
        } else {
          _x[i] *= least / d;
          _y[i] *= least / d;
        }
      }
    }
  }

  /// The least space between the edges of [i]'s and [j]'s dots: the usual
  /// gap inside a group or between loners; across an area's edge, the
  /// area's padding plus the wider [MapLayout.groupGap].
  double _gapBetween(int i, int j) {
    final gi = _groupOf[i];
    final gj = _groupOf[j];
    if (gi == gj) return MapLayout.dotGap;
    final areas = (gi == _noGroup ? 0 : 1) + (gj == _noGroup ? 0 : 1);
    return areas * MapLayout.areaPadding + MapLayout.groupGap;
  }

  (double, double) _centre(List<int> members) {
    var x = 0.0;
    var y = 0.0;
    for (final i in members) {
      x += _x[i];
      y += _y[i];
    }
    return (x / members.length, y / members.length);
  }

  MapSpot _groupSpot(List<int> members) {
    final (cx, cy) = _centre(members);
    var reach = 0.0;
    for (final i in members) {
      final dx = _x[i] - cx;
      final dy = _y[i] - cy;
      reach = math.max(reach, math.sqrt(dx * dx + dy * dy) + _r[i]);
    }
    return MapSpot(x: cx, y: cy, radius: reach);
  }
}
