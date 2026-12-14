import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:orbit/presentation/map/widgets/map_group_names.dart';

void main() {
  const view = Size(400, 600);
  const pill = Size(100, 20);

  GroupNameCandidate group(String id, int people, Rect area, {Offset? top}) =>
      GroupNameCandidate(
        id: id,
        people: people,
        area: area,
        top: top ?? area.topCenter,
        bottom: area.bottomCenter,
        size: pill,
      );

  test("a name sits on its area's top edge", () {
    final placed = MapGroupNames.place([
      group('a', 3, const Rect.fromLTWH(150, 200, 100, 100)),
    ], view);
    expect(placed['a'], Rect.fromLTWH(150, 200 - pill.height / 2, 100, 20));
  });

  test("the name follows the area's highest point, not its middle", () {
    final placed = MapGroupNames.place([
      group(
        'a',
        3,
        const Rect.fromLTWH(100, 200, 200, 100),
        top: const Offset(270, 200),
      ),
    ], view);
    expect(placed['a']!.center.dx, 270);
  });

  test('two names in one spot: the bigger group keeps the top edge, the '
      'other moves to its bottom edge', () {
    final placed = MapGroupNames.place([
      group('small', 2, const Rect.fromLTWH(150, 200, 100, 100)),
      group('big', 6, const Rect.fromLTWH(160, 200, 100, 100)),
    ], view);
    expect(placed['big']!.center.dy, 200);
    expect(placed['small']!.center.dy, 300);
  });

  test('no free spot: the name is left out', () {
    final placed = MapGroupNames.place([
      group('a', 5, const Rect.fromLTWH(150, 200, 100, 100)),
      group('b', 4, const Rect.fromLTWH(150, 200, 100, 100)),
      group('c', 3, const Rect.fromLTWH(150, 200, 100, 100)),
    ], view);
    expect(placed.keys, unorderedEquals(['a', 'b']));
  });

  test('placed names never overlap', () {
    final placed = MapGroupNames.place([
      for (var i = 0; i < 30; i++)
        group(
          'g$i',
          i % 7 + 2,
          Rect.fromLTWH(20.0 * i % 300, 15.0 * i, 80, 80),
        ),
    ], view);
    final rects = placed.values.toList();
    for (var i = 0; i < rects.length; i++) {
      for (var j = i + 1; j < rects.length; j++) {
        expect(rects[i].overlaps(rects[j]), isFalse);
      }
    }
  });

  test('zoomed in past the group top: the name stays pinned in view', () {
    final placed = MapGroupNames.place([
      group('a', 3, const Rect.fromLTWH(-500, -800, 1400, 1400)),
    ], view);
    final name = placed['a']!;
    expect(name.top, MapGroupNames.edgeMargin);
    expect(name.left, greaterThanOrEqualTo(MapGroupNames.edgeMargin));
    expect(
      name.right,
      lessThanOrEqualTo(view.width - MapGroupNames.edgeMargin),
    );
  });

  test('groups off screen get no name', () {
    final placed = MapGroupNames.place([
      group('a', 3, const Rect.fromLTWH(900, 900, 100, 100)),
    ], view);
    expect(placed, isEmpty);
  });
}
