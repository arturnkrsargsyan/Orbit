import 'dart:typed_data';
import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;
import 'package:orbit/presentation/people/photo/photo_fitting.dart';
import 'package:orbit_core/orbit_core.dart';

import '../../../helpers/test_photos.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('cuts the chosen square into a small JPEG', () async {
    final picture = await PhotoFitting.open(
      img.encodePng(redAndBlue(800, 400)),
    );
    // Around where red meets blue.
    final jpeg = await PhotoFitting.crop(
      picture,
      const Rect.fromLTWH(300, 100, 200, 200),
    );
    final saved = img.decodeJpg(jpeg)!;
    expect((saved.width, saved.height), (384, 384));
    expect(jpeg.length, lessThan(PersonPhoto.maxBytes));
    final left = saved.getPixel(50, 200);
    final right = saved.getPixel(330, 200);
    expect(left.r, greaterThan(200));
    expect(left.b, lessThan(60));
    expect(right.b, greaterThan(200));
    expect(right.r, lessThan(60));
  });

  test('a sideways phone picture opens upright and smaller, and keeps '
      'nothing about where it was taken', () async {
    final sideways = redAndBlue(3000, 1500);
    // 6: the camera was held upright, so turn it to show it.
    sideways.exif.imageIfd.orientation = 6;
    sideways.exif.imageIfd.make = 'Some camera';
    sideways.exif.gpsIfd.data[1] = img.IfdValueAscii('N');
    final bytes = img.encodeJpg(sideways);
    expect(img.decodeJpgExif(bytes)?.imageIfd.make, 'Some camera');

    final picture = await PhotoFitting.open(bytes);
    expect((picture.width, picture.height), (1024, 2048));

    final jpeg = await PhotoFitting.crop(
      picture,
      const Rect.fromLTWH(0, 0, 1024, 1024),
    );
    expect(img.decodeJpgExif(jpeg)?.isEmpty ?? true, isTrue);
  });

  test('a see-through picture gets a white background', () async {
    final empty = img.Image(width: 10, height: 10, numChannels: 4);
    final picture = await PhotoFitting.open(img.encodePng(empty));
    final jpeg = await PhotoFitting.crop(
      picture,
      const Rect.fromLTWH(0, 0, 10, 10),
    );
    expect(img.decodeJpg(jpeg)!.getPixel(100, 100).r, greaterThan(250));
  });

  test('something that is no picture throws', () async {
    await expectLater(
      PhotoFitting.open(Uint8List.fromList([1, 2, 3])),
      throwsA(anything),
    );
  });
}
