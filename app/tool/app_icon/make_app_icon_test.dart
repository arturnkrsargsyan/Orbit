import 'dart:io';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:orbit/presentation/core/theme/orbit_palettes.dart';

/// Draws Orbit's icon, "Lit planet" (vault: D051 Lit planet icon), and
/// writes the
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
        _LitPlanet.paint(canvas, size, scale: _tileScale);
      });
      // Android adaptive icon: the system crops the tile to any shape, so
      // the drawing stays inside the safe circle.
      await _write('foreground.png', _canvasSize, (canvas, size) {
        _LitPlanet.paint(canvas, size, scale: _adaptiveScale);
      });
      // Android 13+ themed icons: one colour, which the system tints. The
      // notification icon is the same shape, as a vector:
      // android/app/src/main/res/drawable/ic_notification.xml.
      await _write('monochrome.png', _canvasSize, (canvas, size) {
        _LitPlanet.paint(canvas, size, scale: _adaptiveScale, mono: true);
      });
      // Android 12+ launch screen: same rule as the adaptive icon.
      await _write('splash_android12.png', _android12SplashSize, (
        canvas,
        size,
      ) {
        _LitPlanet.paint(canvas, size, scale: _android12SplashScale);
      });
      // Older Android and iOS launch screens: on a clay disc, as on the
      // icon, so the cream planet shows on the cream light-mode background.
      await _write('splash.png', _splashSize, (canvas, size) {
        final centre = size.center(Offset.zero);
        canvas.drawCircle(centre, size.width / 2, Paint()..color = _background);
        _LitPlanet.paint(canvas, size, scale: _splashDiscScale);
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

/// The clay accent: a strong colour behind a simple shape, as the icons
/// around it on a home screen have (owner, 2026-12-22).
final Color _background = OrbitPalettes.terracotta.dark.accent;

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

/// The drawing, in a 100 × 100 box centred on the planet: a cream planet
/// lit amber from the upper right, with a steep cream ring passing behind
/// it and in front of it.
abstract final class _LitPlanet {
  static const double _box = 100;
  static const double _planetRadius = 19;
  static const double _ringRadiusX = 37;
  static const double _ringRadiusY = 11;
  static const double _ringStroke = 6;

  /// The lit side: a circle a little smaller than the planet, moved toward
  /// the light, so the planet keeps a cream crescent on its lower left.
  static const Offset _lightOffset = Offset(8, -7);
  static const double _lightRadius = 17;

  /// The light takes mood 8's amber: warm and bright on clay.
  static const int _lightMood = 8;

  /// Steep, up to the right: more movement than a flat ring.
  static const double _ringTiltDegrees = -38;

  /// In the one-colour icon the ring's front half is cut out of the planet
  /// with this much space either side, so it still reads as passing in
  /// front instead of merging into one blob.
  static const double _monoGap = 3.5;

  static void paint(
    Canvas canvas,
    Size size, {
    required double scale,
    bool mono = false,
  }) {
    const palette = OrbitPalettes.terracotta;
    final cream = mono ? Colors.white : palette.dark.textPrimary;
    final amber = palette.moodScaleDark[_lightMood - 1];
    final ringPaint = Paint()
      ..color = cream
      ..style = PaintingStyle.stroke
      ..strokeWidth = _ringStroke;
    final ring = Rect.fromCenter(
      center: Offset.zero,
      width: _ringRadiusX * 2,
      height: _ringRadiusY * 2,
    );
    const tilt = _ringTiltDegrees * math.pi / 180;
    // The ring's lower half, in its own turned frame, is the half in front.
    final front = Path()..addArc(ring, 0, math.pi);

    canvas
      ..save()
      ..translate(size.width / 2, size.height / 2)
      ..scale(size.width / _box * scale);
    if (mono) canvas.saveLayer(null, Paint());

    canvas
      ..save()
      ..rotate(tilt)
      ..drawOval(ring, ringPaint)
      ..restore()
      ..drawCircle(Offset.zero, _planetRadius, Paint()..color = cream);

    if (mono) {
      canvas
        ..save()
        ..rotate(tilt)
        ..drawPath(
          front,
          Paint()
            ..blendMode = BlendMode.clear
            ..style = PaintingStyle.stroke
            ..strokeWidth = _ringStroke + _monoGap * 2,
        )
        ..restore();
    } else {
      canvas
        ..save()
        ..clipPath(
          Path()..addOval(
            Rect.fromCircle(center: Offset.zero, radius: _planetRadius),
          ),
        )
        ..drawCircle(_lightOffset, _lightRadius, Paint()..color = amber)
        ..restore();
    }

    canvas
      ..save()
      ..rotate(tilt)
      ..drawPath(front, ringPaint)
      ..restore();

    if (mono) canvas.restore();
    canvas.restore();
  }
}
