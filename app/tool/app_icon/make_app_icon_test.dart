import 'dart:io';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:orbit/presentation/core/theme/orbit_palettes.dart';

/// Draws Orbit's icon, "Orbit ring" (vault: D046 App icon), and writes the
/// PNGs that `flutter_launcher_icons` and `flutter_native_splash` turn into
/// every platform's icons and launch screens. Not part of the test suite;
/// run it after changing the icon or the palette:
///
/// ```sh
/// flutter test tool/app_icon/make_app_icon_test.dart
/// dart run flutter_launcher_icons
/// dart run flutter_native_splash:create
/// ```
void main() {
  testWidgets('writes the icon PNGs', (tester) async {
    await tester.runAsync(() async {
      Directory(_outDir).createSync(recursive: true);
      // iOS, Windows and old Android: the whole tile, which the system
      // rounds itself.
      await _write('icon.png', _canvasSize, (canvas, size) {
        canvas.drawRect(Offset.zero & size, Paint()..color = _background);
        _OrbitRing.paint(canvas, size, scale: _tileScale);
      });
      // Android adaptive icon: the system crops the tile to any shape, so
      // the drawing stays inside the safe circle.
      await _write('foreground.png', _canvasSize, (canvas, size) {
        _OrbitRing.paint(canvas, size, scale: _adaptiveScale);
      });
      // Android 13+ themed icons: one colour, which the system tints.
      await _write('monochrome.png', _canvasSize, (canvas, size) {
        _OrbitRing.paint(canvas, size, scale: _adaptiveScale, mono: true);
      });
      // Android 12+ launch screen: same rule as the adaptive icon.
      await _write('splash_android12.png', _android12SplashSize, (
        canvas,
        size,
      ) {
        _OrbitRing.paint(canvas, size, scale: _android12SplashScale);
      });
      // Older Android and iOS launch screens: on a charcoal disc, so the
      // cream planet still shows on the cream light-mode background.
      await _write('splash.png', _splashSize, (canvas, size) {
        final centre = size.center(Offset.zero);
        canvas.drawCircle(centre, size.width / 2, Paint()..color = _background);
        _OrbitRing.paint(canvas, size, scale: _splashDiscScale);
      });
    });
  });
}

const String _outDir = 'assets/icon';

/// Platform tools expect a 1024 px source.
const double _canvasSize = 1024;

/// Android 12's splash image is 1152 px, its visible circle 768 px.
const double _android12SplashSize = 1152;

/// Shown at 4× density, so 512 px is 128 dp on screen.
const double _splashSize = 512;

/// How much of the drawing's own room it fills: the full sketch on the
/// tile; inside the safe circle (768 of 1152 px) for Android 12's launch
/// screen; with a margin on the disc. Adaptive icons get the full sketch
/// too: `flutter_launcher_icons` already insets them by 16%, which keeps
/// the drawing inside Android's 66 dp safe circle.
const double _tileScale = 1;
const double _adaptiveScale = 1;
const double _android12SplashScale = 0.78;
const double _splashDiscScale = 1.05;

final Color _background = OrbitPalettes.terracotta.dark.background;

Future<void> _write(
  String name,
  double side,
  void Function(Canvas canvas, Size size) draw,
) async {
  final recorder = ui.PictureRecorder();
  final size = Size.square(side);
  draw(Canvas(recorder), size);
  final image = await recorder.endRecording().toImage(
    side.round(),
    side.round(),
  );
  final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
  File('$_outDir/$name').writeAsBytesSync(bytes!.buffer.asUint8List());
}

/// The drawing, in a 100 × 100 box centred on the planet: a cream planet,
/// a tilted clay ring behind it, an amber moon on the ring's right end.
abstract final class _OrbitRing {
  static const double _box = 100;
  static const double _planetRadius = 15;
  static const double _ringRadiusX = 36;
  static const double _ringRadiusY = 15;
  static const double _ringStroke = 5;
  static const double _moonRadius = 6.5;

  /// The moon takes mood 8's amber: warm and bright on charcoal.
  static const int _moonMood = 8;

  /// Up and to the right, as if seen a little from above.
  static const double _ringTiltDegrees = -24;

  /// In the one-colour icon the ring stops short of the planet, so the two
  /// don't merge into one shape.
  static const double _monoGap = 3;

  static void paint(
    Canvas canvas,
    Size size, {
    required double scale,
    bool mono = false,
  }) {
    const palette = OrbitPalettes.terracotta;
    final cream = mono ? Colors.white : palette.dark.textPrimary;
    final clay = mono ? Colors.white : palette.dark.accent;
    final amber = mono ? Colors.white : palette.moodScaleDark[_moonMood - 1];

    canvas
      ..save()
      ..translate(size.width / 2, size.height / 2)
      ..scale(size.width / _box * scale);
    if (mono) canvas.saveLayer(null, Paint());

    const tilt = _ringTiltDegrees * math.pi / 180;
    canvas
      ..save()
      ..rotate(tilt)
      ..drawOval(
        Rect.fromCenter(
          center: Offset.zero,
          width: _ringRadiusX * 2,
          height: _ringRadiusY * 2,
        ),
        Paint()
          ..color = clay
          ..style = PaintingStyle.stroke
          ..strokeWidth = _ringStroke,
      )
      ..restore();

    if (mono) {
      canvas.drawCircle(
        Offset.zero,
        _planetRadius + _monoGap,
        Paint()..blendMode = BlendMode.clear,
      );
    }
    canvas.drawCircle(Offset.zero, _planetRadius, Paint()..color = cream);

    // The ring's right end, turned with the ring.
    final moon = Offset(
      _ringRadiusX * math.cos(tilt),
      _ringRadiusX * math.sin(tilt),
    );
    canvas.drawCircle(moon, _moonRadius, Paint()..color = amber);

    if (mono) canvas.restore();
    canvas.restore();
  }
}
