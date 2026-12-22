import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;

/// A made-up picture: red on its left half, blue on its right.
img.Image redAndBlue(int width, int height) {
  final picture = img.Image(width: width, height: height);
  for (final pixel in picture) {
    pixel.x < width / 2 ? pixel.setRgb(255, 0, 0) : pixel.setRgb(0, 0, 255);
  }
  return picture;
}

Uint8List redAndBlueJpeg({int width = 64, int height = 64}) =>
    img.encodeJpg(redAndBlue(width, height));

/// Lets pictures load: decoding happens outside the test's own clock, in
/// a few steps.
Future<void> loadPictures(WidgetTester tester) async {
  for (var i = 0; i < 10; i++) {
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 10)),
    );
    await tester.pump(const Duration(milliseconds: 50));
  }
}
