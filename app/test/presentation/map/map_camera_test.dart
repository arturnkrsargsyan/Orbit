import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:orbit/presentation/map/widgets/map_camera.dart';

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

  test('dragging right moves the map right', () {
    final cam = camera()..panBy(const Offset(50, 0));
    expect(cam.toScreen(Offset.zero), const Offset(250, 300));
  });
}
