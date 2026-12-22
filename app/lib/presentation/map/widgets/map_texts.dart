import 'package:material_ui/material_ui.dart';
import 'package:orbit/presentation/map/widgets/map_labels.dart';
import 'package:orbit/presentation/map/widgets/map_person_names.dart';
import 'package:orbit/presentation/map/widgets/map_style.dart';
import 'package:orbit_core/orbit_core.dart';

/// Every piece of text on the map, laid out once per map instead of once
/// per frame: with 200 people that's the difference between a smooth pan
/// and a stutter.
///
/// Initials and "You" are laid out at map size and scaled with the zoom;
/// names and group names stay one size on screen.
final class MapTexts {
  MapTexts(PeopleMap map, MapStyle style)
    : you = _laidOut(
        'You',
        style.initials.copyWith(
          color: style.onYou,
          fontSize: MapLayout.youRadius * _initialsShare,
        ),
      ),
      initials = {
        for (final person in map.people)
          person.id: _laidOut(
            person.initials,
            style.initials.copyWith(
              color: style.initialsOn(person),
              fontSize: MapLayout.radiusFor(person.size) * _initialsShare,
            ),
          ),
      },
      names = {
        for (final MapEntry(key: id, value: name) in MapPersonNames.shortNames(
          map.people.map((p) => p.person),
        ).entries)
          id: _laidOut(name, style.name),
      },
      groups = {
        for (final group in map.groups)
          group.id: _laidOut(MapLabels.group(group), style.groupName),
      };

  /// Initials' font size against the dot's radius: two letters fill the
  /// dot without touching its edge.
  static const double _initialsShare = 0.75;

  final TextPainter you;
  final Map<String, TextPainter> initials;
  final Map<String, TextPainter> names;
  final Map<String, TextPainter> groups;

  static TextPainter _laidOut(String text, TextStyle style) => TextPainter(
    text: TextSpan(text: text, style: style),
    textDirection: TextDirection.ltr,
    maxLines: 1,
  )..layout();

  void dispose() {
    you.dispose();
    for (final painter in [
      ...initials.values,
      ...names.values,
      ...groups.values,
    ]) {
      painter.dispose();
    }
  }
}
