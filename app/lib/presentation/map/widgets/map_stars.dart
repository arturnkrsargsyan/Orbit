import 'dart:math' as math;
import 'dart:ui';

/// A faint star field behind the map. It moves slower than the map when
/// you pan, so the map feels like it floats in front of it (vault: D037).
final class MapStars {
  MapStars._(this._layers);

  factory MapStars.generate() {
    // A fixed seed: the same sky every time.
    final random = math.Random(_seed);
    return MapStars._([
      for (final opacity in _layerOpacities)
        (
          opacity,
          [
            for (var i = 0; i < _starsPerLayer; i++)
              Offset(random.nextDouble() * tile, random.nextDouble() * tile),
          ],
        ),
    ]);
  }

  static const int _seed = 7;

  /// The sky repeats every [tile] screen pixels each way: big enough that
  /// the repeat doesn't show.
  static const double tile = 512;

  /// Brightness layers; a few bright stars, more faint ones.
  static const List<double> _layerOpacities = [0.12, 0.2, 0.32];
  static const int _starsPerLayer = 24;

  /// How much of a pan the sky follows: a quarter feels distant.
  static const double parallax = 0.25;

  static const double _starSize = 1.6;

  final List<(double opacity, List<Offset> stars)> _layers;

  /// Paints the sky over [size], shifted by [shift] screen pixels.
  void paint(Canvas canvas, Size size, Offset shift, Color color) {
    double wrap(double v) => (v % tile + tile) % tile;
    for (final (opacity, stars) in _layers) {
      final points = <Offset>[];
      for (final star in stars) {
        final x0 = wrap(star.dx + shift.dx);
        final y0 = wrap(star.dy + shift.dy);
        for (var x = x0; x < size.width; x += tile) {
          for (var y = y0; y < size.height; y += tile) {
            points.add(Offset(x, y));
          }
        }
      }
      canvas.drawPoints(
        PointMode.points,
        points,
        Paint()
          ..color = color.withValues(alpha: opacity)
          ..strokeWidth = _starSize
          ..strokeCap = StrokeCap.round,
      );
    }
  }
}
