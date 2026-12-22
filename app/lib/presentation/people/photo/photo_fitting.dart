import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:image/image.dart' as img;

/// Turns a chosen picture into a person's photo: a small square JPEG (vault:
/// D059). It is drawn anew, so where and with what it was taken stays
/// behind in the original.
abstract final class PhotoFitting {
  /// Sharp as the largest avatar on any phone (96 wide, at most 4 pixels
  /// to a point), and still only some 40 KB.
  static const int side = 384;

  /// JPEG quality where faces show no blocks and more only adds bytes.
  static const int _quality = 85;

  /// The longest side a picture is opened at: sharp even at the closest
  /// zoom, without a phone's 50 megapixels taking 200 MB of memory.
  static const int _maxOpened = 2048;

  /// Opens [bytes], upright. Throws when it's not a picture this device can
  /// read.
  static Future<ui.Image> open(Uint8List bytes) async {
    final codec = await ui.instantiateImageCodecWithSize(
      await ui.ImmutableBuffer.fromUint8List(bytes),
      getTargetSize: (width, height) {
        final scale = _maxOpened / math.max(width, height);
        return scale >= 1
            ? const ui.TargetImageSize()
            : ui.TargetImageSize(
                width: (width * scale).round(),
                height: (height * scale).round(),
              );
      },
    );
    try {
      return (await codec.getNextFrame()).image;
    } finally {
      codec.dispose();
    }
  }

  /// The [source] square of [picture] as the JPEG to save.
  static Future<Uint8List> crop(ui.Image picture, ui.Rect source) async {
    final target = ui.Rect.fromLTWH(0, 0, side.toDouble(), side.toDouble());
    final recorder = ui.PictureRecorder();
    ui.Canvas(recorder)
      // JPEG has no transparency; without this it would turn black.
      ..drawRect(target, ui.Paint()..color = const ui.Color(0xFFFFFFFF))
      ..drawImageRect(
        picture,
        source,
        target,
        ui.Paint()..filterQuality = ui.FilterQuality.medium,
      );
    final drawing = recorder.endRecording();
    final small = await drawing.toImage(side, side);
    drawing.dispose();
    final pixels = await small.toByteData();
    small.dispose();
    return img.encodeJpg(
      img.Image.fromBytes(
        width: side,
        height: side,
        bytes: pixels!.buffer,
        numChannels: 4,
      ),
      quality: _quality,
    );
  }
}
