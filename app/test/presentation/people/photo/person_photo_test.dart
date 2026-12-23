import 'dart:typed_data';

import 'package:flutter/gestures.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;
import 'package:material_ui/material_ui.dart';
import 'package:orbit/presentation/core/ui/widgets/person_avatar.dart';
import 'package:orbit/presentation/home_shell/widgets/home_tab.dart';
import 'package:orbit/presentation/map/widgets/map_camera.dart';
import 'package:orbit/presentation/map/widgets/map_view.dart';
import 'package:orbit/presentation/people/photo/photo_frame.dart';
import 'package:orbit_core/orbit_core.dart';
import 'package:orbit_core/testing.dart';

import '../../../helpers/fake_photo_picker.dart';
import '../../../helpers/home_tabs.dart';
import '../../../helpers/load_inter.dart';
import '../../../helpers/pump_orbit_app.dart';
import '../../../helpers/test_photos.dart';

/// Choosing, fitting, showing and removing a person's photo (vault: D059).
void main() {
  setUpAll(loadInter);

  final ani = Person(
    id: 'ani',
    name: 'Ani Petrosyan',
    closeness: Score(8),
    createdAt: DateTime.utc(2026),
  );

  Finder photoIn(Finder avatar) =>
      find.descendant(of: avatar, matching: find.byType(RawImage));

  /// Ani's avatar shows a picture, not only initials.
  Finder anisPhoto() => photoIn(find.byType(PersonAvatar)).first;

  /// What the screen shows at [points]. The map paints its photos, so no
  /// widget tells.
  Future<List<Color>> colorsAt(WidgetTester tester, List<Offset> points) async {
    final layer = tester.binding.renderViews.first.debugLayer! as OffsetLayer;
    final size = tester.view.physicalSize / tester.view.devicePixelRatio;
    final pixels = (await tester.runAsync(() async {
      final image = await layer.toImage(Offset.zero & size);
      final data = await image.toByteData();
      image.dispose();
      return data!;
    }))!;
    Color at(Offset point) {
      final pixel =
          (point.dy.round() * size.width.round() + point.dx.round()) * 4;
      return Color.fromARGB(
        pixels.getUint8(pixel + 3),
        pixels.getUint8(pixel),
        pixels.getUint8(pixel + 1),
        pixels.getUint8(pixel + 2),
      );
    }

    return [for (final point in points) at(point)];
  }

  Future<void> openAni(WidgetTester tester) async {
    await openPeopleList(tester);
    await tester.tap(find.text('Ani Petrosyan'));
    await tester.pumpAndSettle();
  }

  Future<void> edit(WidgetTester tester) async {
    await tester.tap(find.byTooltip('Edit'));
    await tester.pumpAndSettle();
  }

  Future<void> save(WidgetTester tester) async {
    await tester.tap(find.widgetWithText(FilledButton, 'Save'));
    await tester.pumpAndSettle();
    await loadPictures(tester);
  }

  testWidgets('chosen, fitted, saved, shown everywhere, then removed', (
    tester,
  ) async {
    final people = FakePersonRepository(people: [ani]);
    final picker = FakePhotoPicker(
      picked: redAndBlueJpeg(width: 800, height: 400),
    );
    await pumpOrbitApp(tester, people: people, photoPicker: picker);
    await openAni(tester);
    expect(find.text('AP'), findsWidgets);
    await edit(tester);

    await tester.tap(find.byTooltip('Add a photo'));
    await tester.pumpAndSettle();
    await loadPictures(tester);
    expect(find.text('Fit the photo'), findsOneWidget);

    // Drag the picture right as far as it goes: only its red half shows.
    await tester.drag(find.byType(PhotoFrame), const Offset(600, 0));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilledButton, 'Use photo'));
    await loadPictures(tester);
    await tester.pumpAndSettle();
    expect(find.text('Fit the photo'), findsNothing);
    expect(find.byTooltip('Change or remove the photo'), findsOneWidget);
    expect(
      (await people.loadPhoto('ani')).isLeft(),
      isTrue,
      reason: 'it saves with the form, not before',
    );

    await save(tester);
    final saved = (await people.loadPhoto('ani'))
        .getOrElse((f) => throw StateError(f.message));
    final corner = img.decodeJpg(saved)!.getPixel(370, 200);
    expect(corner.r, greaterThan(200), reason: 'the part it was dragged to');
    expect(anisPhoto(), findsOneWidget);

    await edit(tester);
    await tester.tap(find.byTooltip('Change or remove the photo'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Remove photo'));
    await tester.pumpAndSettle();
    expect(find.byTooltip('Add a photo'), findsOneWidget);
    await save(tester);
    expect((await people.loadPhoto('ani')).isLeft(), isTrue);
    expect(find.text('AP'), findsWidgets);
  });

  testWidgets('the list and the map show it', (tester) async {
    await pumpOrbitApp(
      tester,
      people: FakePersonRepository(
        people: [ani],
        photos: {'ani': redAndBlueJpeg()},
      ),
    );
    await openTab(tester, HomeTab.people);
    await loadPictures(tester);
    final view = find.byType(MapView);
    final spot = tester.widget<MapView>(view).layout.spots['ani']!;
    final dot = tester.getCenter(view) + Offset(spot.x, spot.y);
    final colors = await colorsAt(tester, [
      dot - Offset(spot.radius / 3, 0),
      dot + Offset(spot.radius / 3, 0),
      dot + Offset(spot.radius * 0.9, 0),
    ]);
    // Never met, so the circle fades; the photo doesn't.
    expect(colors[0].r, greaterThan(0.9), reason: 'red half');
    expect(colors[0].b, lessThan(0.2), reason: 'red half');
    expect(colors[1].b, greaterThan(0.9), reason: 'blue half');
    expect(colors[1].r, lessThan(0.2), reason: 'blue half');
    expect(colors[2].r, greaterThan(0.2), reason: 'the ring around it');

    await openPeopleList(tester);
    await loadPictures(tester);
    expect(anisPhoto(), findsOneWidget);
    expect(find.text('AP'), findsNothing);
  });

  testWidgets('zoomed all the way out: a face without a name, or a name '
      'without a face', (tester) async {
    for (final hasPhoto in [true, false]) {
      await pumpOrbitApp(
        tester,
        people: FakePersonRepository(
          people: [ani],
          photos: {if (hasPhoto) 'ani': redAndBlueJpeg()},
        ),
      );
      await openTab(tester, HomeTab.people);
      await loadPictures(tester);
      final view = find.byType(MapView);
      final you = tester.getCenter(view);
      // Far more than it takes to get to the furthest zoom.
      await tester.sendEventToBinding(
        PointerScrollEvent(position: you, scrollDelta: const Offset(0, 5000)),
      );
      await tester.pumpAndSettle();

      final spot = tester.widget<MapView>(view).layout.spots['ani']!;
      final dot = you + Offset(spot.x, spot.y) * MapCamera.minZoom;
      final radius = spot.radius * MapCamera.minDotZoom;
      final face = await colorsAt(tester, [
        dot - Offset(radius / 2, 0),
        dot + Offset(radius / 2, 0),
      ]);
      expect(face[0].r > 0.8 && face[0].b < 0.3, hasPhoto);
      expect(face[1].b > 0.8 && face[1].r < 0.3, hasPhoto);

      // Where "Ani" goes under the dot, next to plain background.
      final background = (await colorsAt(tester, [
        dot + Offset(-40, radius + 12),
      ])).single;
      final under = await colorsAt(tester, [
        for (var x = -8.0; x <= 8; x++)
          for (var y = 6.0; y <= 18; y++) dot + Offset(x, radius + y),
      ]);
      final isNamed = under.any(
        (color) =>
            (color.computeLuminance() - background.computeLuminance()).abs() >
            0.3,
      );
      expect(isNamed, !hasPhoto);
    }
  });

  testWidgets('a damaged photo leaves the initials', (tester) async {
    await pumpOrbitApp(
      tester,
      people: FakePersonRepository(
        people: [ani],
        photos: {
          'ani': Uint8List.fromList([1, 2, 3]),
        },
      ),
    );
    await openTab(tester, HomeTab.people);
    await loadPictures(tester);
    await openPeopleList(tester);
    await loadPictures(tester);
    expect(find.text('AP'), findsWidgets);
  });

  testWidgets('cancelling changes nothing; what is no picture says so', (
    tester,
  ) async {
    final picker = FakePhotoPicker();
    await pumpOrbitApp(
      tester,
      people: FakePersonRepository(people: [ani]),
      photoPicker: picker,
    );
    await openAni(tester);
    await edit(tester);
    await tester.tap(find.byTooltip('Add a photo'));
    await tester.pumpAndSettle();
    expect(find.text('Edit person'), findsOneWidget);

    picker.picked = Uint8List.fromList([1, 2, 3]);
    await tester.tap(find.byTooltip('Add a photo'));
    await tester.pumpAndSettle();
    await loadPictures(tester);
    expect(find.text('Couldn’t open this picture'), findsOneWidget);
    await tester.tap(find.byType(CloseButton));
    await tester.pumpAndSettle();
    expect(find.byTooltip('Add a photo'), findsOneWidget);
    // Nothing changed, so leaving the form asks nothing.
    await tester.tap(find.byTooltip('Close'));
    await tester.pumpAndSettle();
    expect(find.text('Discard changes?'), findsNothing);
  });

  testWidgets('fitting on a narrow phone with the largest text', (
    tester,
  ) async {
    tester.platformDispatcher.textScaleFactorTestValue = 2;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    await pumpOrbitApp(
      tester,
      people: FakePersonRepository(people: [ani]),
      photoPicker: FakePhotoPicker(
        picked: redAndBlueJpeg(width: 400, height: 800),
      ),
      size: const Size(320, 640),
    );
    await openAni(tester);
    await edit(tester);
    await tester.tap(find.byTooltip('Add a photo'));
    await tester.pumpAndSettle();
    await loadPictures(tester);
    expect(find.text('Use photo'), findsOneWidget);
  });

  testWidgets('appearance: closed on every visit, open with a tap', (
    tester,
  ) async {
    // The narrowest phone with Android's largest text.
    tester.platformDispatcher.textScaleFactorTestValue = 2;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    const tall = Tag(id: 'tall', kind: TagKind.appearance, label: 'tall');
    await pumpOrbitApp(
      tester,
      size: const Size(320, 640),
      people: FakePersonRepository(
        people: [
          ani.copyWith(tags: const [tall]),
        ],
      ),
    );
    await openAni(tester);
    for (var visit = 0; visit < 2; visit++) {
      await tester.scrollUntilVisible(
        find.text('Appearance'),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.ensureVisible(find.text('Appearance'));
      await tester.pumpAndSettle();
      expect(find.text('tall'), findsNothing);
      await tester.tap(find.text('Appearance'));
      await tester.pumpAndSettle();
      expect(find.text('tall'), findsOneWidget);
      if (visit == 0) {
        await tester.tap(find.byType(BackButton));
        await tester.pumpAndSettle();
        await openAni(tester);
      }
    }
  });
}
