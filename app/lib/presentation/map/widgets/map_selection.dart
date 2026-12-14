import 'package:material_ui/material_ui.dart';
import 'package:orbit_core/orbit_core.dart';

/// What you've picked on the map (vault: D037): a person, whether their
/// Connections are in focus, and a line whose sentence is showing. A line
/// sits on top of the person: closing it brings their card back.
@immutable
class MapSelection {
  const MapSelection({this.personId, this.focused = false, this.link});

  static const MapSelection none = MapSelection();

  final String? personId;

  /// Everyone but [personId] and the people they're related to steps
  /// back.
  final bool focused;
  final Relation? link;

  /// The person in focus, if Connections is on.
  String? get focusId => focused ? personId : null;

  bool get isEmpty => personId == null && link == null;

  MapSelection withLink(Relation? link) =>
      MapSelection(personId: personId, focused: focused, link: link);

  /// [focusId] and everyone they're related to on [map]; null without a
  /// focus.
  Set<String>? litIn(PeopleMap map) {
    final focus = focusId;
    if (focus == null) return null;
    return {
      focus,
      for (final link in map.linksOf(focus)) ...[
        link.fromPersonId,
        link.toPersonId,
      ],
    };
  }

  @override
  bool operator ==(Object other) =>
      other is MapSelection &&
      other.personId == personId &&
      other.focused == focused &&
      other.link == link;

  @override
  int get hashCode => Object.hash(personId, focused, link);
}
