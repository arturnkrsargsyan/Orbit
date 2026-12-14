import 'package:orbit_core/src/domain/relations/relation.dart';
import 'package:orbit_core/src/domain/tags/tag.dart';

/// People who know each other, drawn together on the map (vault: D037).
final class MapGroup {
  const MapGroup({
    required this.id,
    required this.name,
    required this.personIds,
  });

  /// Two groups of at least this many joined by a single relation stay
  /// apart: your sister's colleague shouldn't pull your family and her
  /// whole office into one blob. Smaller groups do join, so a pair or a
  /// short chain stays one group.
  static const int bridgedMin = 3;

  /// The smallest member id: stays the same while the members do.
  final String id;

  /// The most common relation label inside the group, e.g. "colleague";
  /// null when no relation lies fully inside it.
  final String? name;

  /// At least two, sorted.
  final List<String> personIds;

  /// Groups of [personIds] linked by [links]. People are linked when a
  /// relation joins them, directly or through others, except across a
  /// lone relation between two parts of [bridgedMin] or more. People with
  /// no group aren't in any.
  static List<MapGroup> findAll(
    Iterable<String> personIds,
    List<Relation> links,
  ) {
    final ids = personIds.toSet();
    final edges = [
      for (final link in links)
        if (link.fromPersonId != link.toPersonId &&
            ids.contains(link.fromPersonId) &&
            ids.contains(link.toPersonId))
          link,
    ];
    final cut = _Bridges(edges).worthCutting();

    final parent = <String, String>{};
    String root(String id) {
      var at = id;
      while (parent[at] != null && parent[at] != at) {
        at = parent[at]!;
      }
      return at;
    }

    for (final edge in edges) {
      if (cut.contains(edge.id)) continue;
      final a = root(edge.fromPersonId);
      final b = root(edge.toPersonId);
      if (a == b) continue;
      // The smaller id becomes the root, so the result never depends on
      // the order of the relations.
      if (a.compareTo(b) < 0) {
        parent[b] = a;
        parent[a] = a;
      } else {
        parent[a] = b;
        parent[b] = b;
      }
    }

    final members = <String, List<String>>{};
    for (final id in parent.keys) {
      (members[root(id)] ??= []).add(id);
    }
    final groups = [
      for (final MapEntry(key: id, value: people) in members.entries)
        if (people.length > 1)
          MapGroup(
            id: id,
            name: _nameOf(people.toSet(), edges),
            personIds: people..sort(),
          ),
    ]..sort((a, b) => a.id.compareTo(b.id));
    return groups;
  }

  /// The most used label among relations inside [people]; ties go to the
  /// first alphabetically, so the name doesn't flicker.
  static String? _nameOf(Set<String> people, List<Relation> edges) {
    final counts = <String, int>{};
    final labels = <String, String>{};
    for (final edge in edges) {
      if (!people.contains(edge.fromPersonId) ||
          !people.contains(edge.toPersonId)) {
        continue;
      }
      final key = TagLabel.matchKey(edge.label.label);
      counts[key] = (counts[key] ?? 0) + 1;
      labels.putIfAbsent(key, () => edge.label.label);
    }
    if (counts.isEmpty) return null;
    String? best;
    for (final MapEntry(:key, value: count) in counts.entries) {
      final bestCount = best == null ? 0 : counts[best]!;
      if (count > bestCount ||
          (count == bestCount && key.compareTo(best!) < 0)) {
        best = key;
      }
    }
    return labels[best];
  }
}

/// Finds relations that are the only link between two parts (bridges),
/// with the size of each side.
final class _Bridges {
  _Bridges(this._edges) {
    for (final edge in _edges) {
      (_around[edge.fromPersonId] ??= []).add(edge);
      (_around[edge.toPersonId] ??= []).add(edge);
    }
  }

  final List<Relation> _edges;
  final Map<String, List<Relation>> _around = {};
  final Map<String, int> _order = {};
  final Map<String, int> _low = {};
  final Map<String, int> _below = {};
  final List<(String edge, String child)> _found = [];

  /// Ids of bridges with [MapGroup.bridgedMin] or more on both sides.
  Set<String> worthCutting() {
    final starts = _around.keys.toList()..sort();
    final cut = <String>{};
    for (final start in starts) {
      if (_order.containsKey(start)) continue;
      _found.clear();
      _visit(start, null);
      final whole = _below[start]!;
      for (final (edge, child) in _found) {
        final side = _below[child]!;
        if (side >= MapGroup.bridgedMin &&
            whole - side >= MapGroup.bridgedMin) {
          cut.add(edge);
        }
      }
    }
    return cut;
  }

  /// Tarjan's bridge search. Edges are told apart by id, so two relations
  /// between the same pair are never a bridge.
  void _visit(String person, String? viaEdge) {
    _order[person] = _low[person] = _order.length;
    _below[person] = 1;
    final around = [..._around[person]!]..sort((a, b) => a.id.compareTo(b.id));
    for (final edge in around) {
      if (edge.id == viaEdge) continue;
      final other = edge.fromPersonId == person
          ? edge.toPersonId
          : edge.fromPersonId;
      if (_order.containsKey(other)) {
        _low[person] = _min(_low[person]!, _order[other]!);
        continue;
      }
      _visit(other, edge.id);
      _below[person] = _below[person]! + _below[other]!;
      _low[person] = _min(_low[person]!, _low[other]!);
      if (_low[other]! > _order[person]!) _found.add((edge.id, other));
    }
  }

  static int _min(int a, int b) => a < b ? a : b;
}
