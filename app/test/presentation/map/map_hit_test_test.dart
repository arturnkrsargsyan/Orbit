import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:orbit/presentation/map/widgets/map_camera.dart';
import 'package:orbit/presentation/map/widgets/map_hit_test.dart';
import 'package:orbit_core/orbit_core.dart';

void main() {
  const view = Size(400, 600);
  // Zoom 1, you in the middle: map (x, y) is screen (x + 200, y + 300).
  final camera = MapCamera(vsync: const TestVSync())..viewSize = view;
  Offset screen(double x, double y) => Offset(x + 200, y + 300);

  final map = PeopleMap.build(
    InsightData(
      moods: const [],
      interactions: const [],
      people: [
        for (final id in ['ani', 'ben', 'cat'])
          Person(
            id: id,
            name: id,
            closeness: Score(5),
            createdAt: DateTime.utc(2026),
          ),
      ],
      plans: const [],
    ),
    [
      const Relation(
        id: 'r1',
        fromPersonId: 'ani',
        toPersonId: 'ben',
        label: Tag(id: 't', kind: TagKind.relation, label: 'sister'),
      ),
    ],
    today: LocalDate(2026, 6, 1),
  );
  const spots = {
    'ani': MapSpot(x: -100, y: 0, radius: 20),
    'ben': MapSpot(x: 100, y: 0, radius: 20),
    // Small, so the finger-sized target is bigger than the dot.
    'cat': MapSpot(x: 0, y: 200, radius: 5),
  };

  MapHit? at(Offset point, {bool Function(Relation)? lineFilter}) =>
      MapHitTest.at(
        point,
        map: map,
        spotOf: (id) => spots[id]!,
        camera: camera,
        lineFilter: lineFilter,
      );

  test('a tap on a dot finds its person', () {
    final hit = at(screen(-95, 5));
    expect(hit, isA<MapHitPerson>());
    expect((hit! as MapHitPerson).personId, 'ani');
  });

  test('a small dot still takes a finger-sized tap', () {
    final hit = at(screen(0, 200 + MapHitTest.touchRadius - 1));
    expect((hit! as MapHitPerson).personId, 'cat');
  });

  test('a tap on the curved line finds the relation', () {
    final bend = MapHitTest.bendOf(screen(-100, 0), screen(100, 0));
    // The curve passes halfway between the middle and its control point.
    final onCurve = Offset(200, (300 + bend.dy) / 2);
    final hit = at(onCurve);
    expect(hit, isA<MapHitLink>());
    expect((hit! as MapHitLink).link.id, 'r1');
  });

  test('lines left out by the filter take no taps', () {
    final bend = MapHitTest.bendOf(screen(-100, 0), screen(100, 0));
    final onCurve = Offset(200, (300 + bend.dy) / 2);
    expect(at(onCurve, lineFilter: (_) => false), isNull);
  });

  test('empty space finds nothing', () {
    expect(at(screen(0, -200)), isNull);
  });
}
