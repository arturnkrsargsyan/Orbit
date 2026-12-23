import 'package:material_ui/material_ui.dart';
import 'package:orbit_core/orbit_core.dart';

/// A first name waiting for a place under its dot.
@immutable
class PersonNameCandidate {
  const PersonNameCandidate({
    required this.id,
    required this.closeness,
    required this.rect,
    this.isPicked = false,
  });

  final String id;

  /// Closer people win a contested spot.
  final int closeness;

  /// Where the name would sit on screen.
  final Rect rect;

  /// Whose card is open: named before anyone else.
  final bool isPicked;
}

/// First names on the map (vault: D055, D060): there unless far out a face
/// says it instead. Where two would overlap, the closer person's stays and
/// the other waits for more zoom.
abstract final class MapPersonNames {
  /// The least space between two names side by side, so they read as two.
  static const double spacing = 4;

  /// Closer than this, faces have their names too. Further out names start
  /// to collide, and a group with only some of its names looks as if the
  /// others were missing.
  static const double besideFacesFrom = 0.8;

  /// Whether someone needs a name at [zoom]. Without a photo, always:
  /// nothing else says who it is. Someone you tapped, searched for or
  /// filtered to ([isSingledOut]) too.
  static bool isNeeded({
    required double zoom,
    required bool hasPhoto,
    required bool isSingledOut,
  }) => !hasPhoto || isSingledOut || zoom >= besideFacesFrom;

  /// Ids of those whose names show.
  static Set<String> place(List<PersonNameCandidate> candidates) {
    final order = [...candidates]
      ..sort((a, b) {
        if (a.isPicked != b.isPicked) return a.isPicked ? -1 : 1;
        final byCloseness = b.closeness.compareTo(a.closeness);
        return byCloseness != 0 ? byCloseness : a.id.compareTo(b.id);
      });
    final placed = <String, Rect>{};
    for (final name in order) {
      final wide = Rect.fromLTRB(
        name.rect.left - spacing,
        name.rect.top,
        name.rect.right + spacing,
        name.rect.bottom,
      );
      if (placed.values.any(wide.overlaps)) continue;
      placed[name.id] = name.rect;
    }
    return placed.keys.toSet();
  }

  /// Person id → what the map calls them: the first name; with someone
  /// else of that name around, a last initial too ("Ani K."), and the full
  /// name if even that is shared.
  static Map<String, String> shortNames(Iterable<Person> people) {
    final words = {
      for (final person in people)
        person.id: person.name.trim().split(RegExp(r'\s+')),
    };
    String first(String id) => words[id]!.first;
    String withInitial(String id) {
      final all = words[id]!;
      if (all.length == 1) return all.first;
      final initial = String.fromCharCode(all.last.runes.first).toUpperCase();
      return '${all.first} $initial.';
    }

    Map<String, int> count(String Function(String id) nameOf) {
      final counts = <String, int>{};
      for (final id in words.keys) {
        counts.update(
          nameOf(id).toLowerCase(),
          (n) => n + 1,
          ifAbsent: () => 1,
        );
      }
      return counts;
    }

    final firsts = count(first);
    final initials = count(withInitial);
    return {
      for (final id in words.keys)
        id: firsts[first(id).toLowerCase()] == 1
            ? first(id)
            : initials[withInitial(id).toLowerCase()] == 1
            ? withInitial(id)
            : words[id]!.join(' '),
    };
  }
}
