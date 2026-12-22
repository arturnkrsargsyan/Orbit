import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:orbit/presentation/map/widgets/map_areas.dart';
import 'package:orbit/presentation/map/widgets/map_camera.dart';
import 'package:orbit/presentation/map/widgets/map_style.dart';
import 'package:orbit_core/orbit_core.dart';

void main() {
  const radius = 20.0;
  const view = Size(400, 600);
  final camera = MapCamera(vsync: const TestVSync())..viewSize = view;
  const style = MapStyle(
    lifts: Colors.green,
    drains: Colors.red,
    neutral: Colors.grey,
    you: Colors.blue,
    onYou: Colors.white,
    line: Colors.grey,
    orbit: Colors.grey,
    star: Colors.grey,
    initials: TextStyle(),
    name: TextStyle(),
    groupName: TextStyle(),
    surface: Colors.white,
    background: Colors.white,
    groupTones: [Colors.teal, Colors.indigo],
  );

  Person person(String id) => Person(
    id: id,
    name: id,
    closeness: Score(5),
    createdAt: DateTime.utc(2026),
  );

  var next = 0;
  Relation link(String from, String to) => Relation(
    id: 'r${next++}',
    fromPersonId: from,
    toPersonId: to,
    label: const Tag(id: 'friend', kind: TagKind.relation, label: 'friend'),
  );

  PeopleMap mapOf(List<String> ids, List<Relation> links) => PeopleMap.build(
    InsightData(
      moods: const [],
      interactions: const [],
      people: [for (final id in ids) person(id)],
      plans: const [],
    ),
    links,
    today: LocalDate(2026, 6, 1),
  );

  List<MapArea> areasOf(
    PeopleMap map,
    Map<String, Offset> at, {
    Rect visible = const Rect.fromLTWH(-200, -300, 400, 600),
  }) => MapAreas(map).onScreen(
    spotOf: (id) => MapSpot(x: at[id]!.dx, y: at[id]!.dy, radius: radius),
    camera: camera,
    style: style,
    visible: visible,
  );

  test('a chain stays a chain: no band between its far ends', () {
    final map = mapOf(['a', 'b', 'c'], [link('a', 'b'), link('b', 'c')]);
    final area = areasOf(map, {
      'a': const Offset(-150, 0),
      'b': Offset.zero,
      'c': const Offset(150, 0),
    }).single;
    expect(area.circles, hasLength(3));
    expect(area.bands, hasLength(2));
    expect(area.circles.first.$2, radius + MapLayout.areaPadding);
  });

  test('unrelated members sitting close get a band, so no notch', () {
    final map = mapOf(['a', 'b', 'c'], [link('a', 'b'), link('b', 'c')]);
    final area = areasOf(map, {
      'a': const Offset(-40, 0),
      'b': const Offset(0, -60),
      'c': const Offset(40, 0),
    }).single;
    expect(area.bands, hasLength(3));
  });

  test('the name anchors are the highest and lowest points', () {
    final map = mapOf(['a', 'b'], [link('a', 'b')]);
    final area = areasOf(map, {
      'a': const Offset(-50, -40),
      'b': const Offset(60, 30),
    }).single;
    const edge = radius + MapLayout.areaPadding;
    // Zoom 1, you in the middle of the view.
    expect(area.top, const Offset(200 - 50, 300 - 40 - edge));
    expect(area.bottom, const Offset(200 + 60, 300 + 30 + edge));
  });

  test('groups out of view and loners get no area', () {
    final map = mapOf(['a', 'b', 'loner'], [link('a', 'b')]);
    final at = {
      'a': const Offset(2000, 0),
      'b': const Offset(2080, 0),
      'loner': Offset.zero,
    };
    expect(areasOf(map, at), isEmpty);
  });

  test('a group keeps its colour', () {
    expect(style.toneOf('ani'), style.toneOf('ani'));
    expect(style.groupTones, contains(style.toneOf('ben')));
  });
}
