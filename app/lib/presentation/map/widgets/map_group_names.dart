import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

/// A group's name waiting for a place on screen.
@immutable
class GroupNameCandidate {
  const GroupNameCandidate({
    required this.id,
    required this.people,
    required this.area,
    required this.top,
    required this.bottom,
    required this.size,
  });

  final String id;

  /// How many are in the group: bigger groups win a contested spot.
  final int people;

  /// The group's area on screen.
  final Rect area;

  /// The area's highest and lowest points: its name sits on the edge
  /// there, like a label on a border.
  final Offset top;
  final Offset bottom;

  /// The name's pill.
  final Size size;
}

/// Where group names go so none overlap (vault: D037). Each name sits on
/// its area's top edge, or the bottom edge if that's taken; when you're
/// zoomed in and the group's top is off screen, the name stays pinned
/// inside the view.
abstract final class MapGroupNames {
  /// A pinned name keeps this far from the view's edge.
  static const double edgeMargin = 8;

  /// The least space between two names, so they read as two.
  static const double spacing = 6;

  /// Group id → its pill on screen; groups left out had no free spot or
  /// are off screen. Bigger groups are placed first.
  static Map<String, Rect> place(
    List<GroupNameCandidate> candidates,
    Size view,
  ) {
    final screen = Offset.zero & view;
    final order = [...candidates]
      ..sort((a, b) {
        final bySize = b.people.compareTo(a.people);
        return bySize != 0 ? bySize : a.id.compareTo(b.id);
      });
    final placed = <String, Rect>{};
    bool free(Rect pill) => placed.values.every(
      (other) =>
          !other.inflate(spacing / 2).overlaps(pill.inflate(spacing / 2)),
    );

    for (final name in order) {
      if (!name.area.overlaps(screen)) continue;
      final pill = [
        _above(name, view),
        _below(name, view),
      ].where(free).firstOrNull;
      if (pill != null) placed[name.id] = pill;
    }
    return placed;
  }

  static Rect _above(GroupNameCandidate name, Size view) {
    final top = name.top.dy - name.size.height / 2;
    // Pinned inside the view, but never below the group's own bottom.
    final pinned = math.min(
      math.max(top, edgeMargin),
      name.area.bottom - name.size.height,
    );
    return Offset(_left(name, name.top, view), pinned) & name.size;
  }

  static Rect _below(GroupNameCandidate name, Size view) {
    final top = name.bottom.dy - name.size.height / 2;
    final pinned = math.max(
      math.min(top, view.height - edgeMargin - name.size.height),
      name.area.top,
    );
    return Offset(_left(name, name.bottom, view), pinned) & name.size;
  }

  /// Centred on [anchor], pinned inside the view.
  static double _left(GroupNameCandidate name, Offset anchor, Size view) {
    final centred = anchor.dx - name.size.width / 2;
    final most = view.width - edgeMargin - name.size.width;
    return most < edgeMargin ? centred : centred.clamp(edgeMargin, most);
  }
}
