import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:orbit/presentation/map/widgets/map_camera.dart';
import 'package:orbit_core/orbit_core.dart';

void main() {
  MapCamera camera() =>
      MapCamera(vsync: const TestVSync())..viewSize = const Size(400, 600);

  test('screen and map points convert both ways', () {
    final cam = camera()
      ..panBy(const Offset(30, -10))
      ..zoomTo(2, focal: const Offset(100, 100));
    const point = Offset(123, -45);
    final back = cam.toWorld(cam.toScreen(point));
    expect(back.dx, closeTo(point.dx, 1e-9));
    expect(back.dy, closeTo(point.dy, 1e-9));
  });

  test('you start in the middle of the view', () {
    expect(camera().toScreen(Offset.zero), const Offset(200, 300));
  });

  test('zooming keeps the point under the fingers still', () {
    final cam = camera();
    const focal = Offset(320, 80);
    final before = cam.toWorld(focal);
    cam.zoomTo(1.7, focal: focal);
    final after = cam.toWorld(focal);
    expect(after.dx, closeTo(before.dx, 1e-9));
    expect(after.dy, closeTo(before.dy, 1e-9));
  });

  test('zoom stays within its limits', () {
    final cam = camera()..zoomTo(100, focal: Offset.zero);
    expect(cam.zoom, MapCamera.maxZoom);
    cam.zoomTo(0.001, focal: Offset.zero);
    expect(cam.zoom, MapCamera.minZoom);
  });

  test('dots shrink with the map, but stop before it does', () {
    final cam = camera();
    expect(cam.dotZoom, MapCamera.homeZoom);
    cam.zoomTo(MapCamera.minZoom, focal: Offset.zero);
    expect(cam.dotZoom, MapCamera.minDotZoom);
    expect(cam.dotZoom, greaterThan(cam.zoom));
  });

  test('all the way out, 200 people of all sizes still don’t overlap', () {
    const count = 200;
    final today = LocalDate(2026, 6, 1);
    final people = [
      for (var i = 0; i < count; i++)
        Person(
          id: 'p$i',
          name: 'P$i',
          closeness: Score(i % Score.max + 1),
          createdAt: DateTime.utc(2026),
          // Two in three are in a group of about eight.
          tags: [
            if (i % 3 != 2)
              Tag(id: 'g${i % 17}', kind: TagKind.group, label: 'G${i % 17}'),
          ],
        ),
    ];
    // Met between 0 and 10 times, so dots come in every size.
    const mostMeetings = 10;
    final layout = MapLayout.of(
      PeopleMap.build(
        InsightData(
          moods: const [],
          interactions: [
            for (var i = 0; i < count; i++)
              for (var time = 0; time < i * 7 % (mostMeetings + 1); time++)
                Interaction(
                  id: 'i$i-$time',
                  moment: LocalMoment.fromLocal(
                    DateTime(2026, 5, 1 + time),
                    Duration.zero,
                  ),
                  type: InteractionType.inPerson,
                  participantIds: {'p$i'},
                ),
          ],
          people: people,
          plans: const [],
        ),
        const [],
        today: today,
      ),
    );
    // The layout settles by small pushes, so a gap can end a hair short;
    // under half a pixel nobody sees it.
    const hair = 0.5;
    final spots = layout.spots.values.toList();
    expect({
      for (final spot in spots) spot.radius,
    }, hasLength(mostMeetings + 1));
    for (var i = 0; i < count; i++) {
      for (var j = i + 1; j < count; j++) {
        expect(
          spots[i].distanceTo(spots[j]) * MapCamera.minZoom,
          greaterThanOrEqualTo(
            (spots[i].radius + spots[j].radius) * MapCamera.minDotZoom - hair,
          ),
          reason: '${spots[i]} and ${spots[j]} overlap',
        );
      }
    }
  });

  test('dragging right moves the map right', () {
    final cam = camera()..panBy(const Offset(50, 0));
    expect(cam.toScreen(Offset.zero), const Offset(250, 300));
  });

  testWidgets('fit shows the whole area inside the padding', (tester) async {
    final cam = MapCamera(vsync: tester)..viewSize = const Size(400, 600);
    const area = Rect.fromLTWH(500, -100, 200, 100);
    const padding = EdgeInsets.fromLTRB(20, 20, 20, 200);
    cam.fit(area, padding: padding);
    await tester.pump();
    await tester.pump(MapCamera.flyDuration);

    final room = padding.deflateRect(Offset.zero & const Size(400, 600));
    final topLeft = cam.toScreen(area.topLeft);
    final bottomRight = cam.toScreen(area.bottomRight);
    expect(topLeft.dx, greaterThanOrEqualTo(room.left - 1e-6));
    expect(topLeft.dy, greaterThanOrEqualTo(room.top - 1e-6));
    expect(bottomRight.dx, lessThanOrEqualTo(room.right + 1e-6));
    expect(bottomRight.dy, lessThanOrEqualTo(room.bottom + 1e-6));
    // Centred in the room, not in the view.
    final centre = cam.toScreen(area.center);
    expect(centre.dx, closeTo(room.center.dx, 1e-6));
    expect(centre.dy, closeTo(room.center.dy, 1e-6));
    // Before the test ends: its ticker must be gone by then.
    cam.dispose();
  });

  testWidgets('fit stops at the zoom it is given', (tester) async {
    final cam = MapCamera(vsync: tester)..viewSize = const Size(400, 600);
    cam.fit(const Rect.fromLTWH(0, 0, 10, 10), maxZoom: 1.4);
    await tester.pump();
    await tester.pump(MapCamera.flyDuration);
    expect(cam.zoom, closeTo(1.4, 1e-9));
    cam.dispose();
  });
}
