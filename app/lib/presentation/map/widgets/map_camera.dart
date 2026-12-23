import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/physics.dart';
import 'package:material_ui/material_ui.dart';
import 'package:orbit_core/orbit_core.dart';

/// Which part of the map is on screen: the map point at the view's centre
/// and the zoom (vault: D037). Moves by hand (pan, pinch, wheel) or on
/// its own (fling, fly-to); any new touch stops a move in progress.
class MapCamera extends ChangeNotifier {
  MapCamera({required TickerProvider vsync})
    : _motion = AnimationController.unbounded(vsync: vsync) {
    _motion.addListener(() => _step?.call(_motion.value));
  }

  /// Far enough out to see 200 people at once.
  static const double minZoom = 0.3;

  /// Dots stop shrinking here while the map goes on to [minZoom], so faces
  /// stay recognisable and whoever you meet often stays bigger (vault:
  /// D060). The most that's safe: at [minZoom], two of the biggest dots as
  /// near as the layout lets them come just touch.
  static const double minDotZoom =
      minZoom *
      (MapLayout.maxDotRadius * 2 + MapLayout.groupGap) /
      (MapLayout.maxDotRadius * 2);

  /// Close enough to read every name, not so close a dot fills the screen.
  static const double maxZoom = 3;

  /// Where the map opens and "Back to me" returns: the closest people
  /// around you at their real size.
  static const double homeZoom = 1;

  /// Long enough to follow where you're going, short enough not to wait.
  static const Duration flyDuration = Duration(milliseconds: 450);

  /// How quickly a fling slows down: Flutter's scroll friction, so the map
  /// coasts like a list does.
  static const double _flingDrag = 0.135;

  /// Slower flings than this (pixels a second) are a lifted finger, not a
  /// throw.
  static const double _minFlingSpeed = 50;

  final AnimationController _motion;
  void Function(double value)? _step;

  Offset _centre = Offset.zero;
  double _zoom = homeZoom;

  /// The view's size; set by the view on every layout.
  Size viewSize = Size.zero;

  Offset get centre => _centre;
  double get zoom => _zoom;

  /// The zoom dots and what's in them are drawn at.
  double get dotZoom => math.max(_zoom, minDotZoom);

  Offset toScreen(Offset world) =>
      (world - _centre) * _zoom + viewSize.center(Offset.zero);

  Offset toWorld(Offset screen) =>
      (screen - viewSize.center(Offset.zero)) / _zoom + _centre;

  /// The map area on screen.
  Rect get visibleWorld => Rect.fromPoints(
    toWorld(Offset.zero),
    toWorld(viewSize.bottomRight(Offset.zero)),
  );

  void stop() {
    _motion.stop();
    _step = null;
  }

  /// Drags the map by [delta] screen pixels.
  void panBy(Offset delta) {
    _centre -= delta / _zoom;
    notifyListeners();
  }

  /// Zooms to [zoom] keeping the map point under [focal] (screen) still.
  void zoomTo(double zoom, {required Offset focal}) {
    final before = toWorld(focal);
    _zoom = zoom.clamp(minZoom, maxZoom);
    _centre += before - toWorld(focal);
    notifyListeners();
  }

  /// Puts [world] in the centre at once (the minimap's drag follows the
  /// finger, no easing).
  void centreOn(Offset world) {
    stop();
    _centre = world;
    notifyListeners();
  }

  /// Flies so all of [world] shows inside the view less [padding], no
  /// closer than [maxZoom] allows; a lone dot doesn't fill the screen.
  void fit(
    Rect world, {
    EdgeInsets padding = EdgeInsets.zero,
    double? maxZoom,
  }) {
    final room = padding.deflateRect(Offset.zero & viewSize);
    if (room.isEmpty) return;
    final zoom = math
        .min(room.width / world.width, room.height / world.height)
        .clamp(minZoom, maxZoom ?? MapCamera.maxZoom);
    // The centre of the room, not of the view, lands on the world's
    // centre.
    final shift = (room.center - viewSize.center(Offset.zero)) / zoom;
    flyTo(world.center - shift, zoom: zoom);
  }

  /// Keeps moving after a throw at [velocity] (screen pixels a second),
  /// slowing down to a stop.
  void fling(Offset velocity) {
    final speed = velocity.distance;
    if (speed < _minFlingSpeed) return;
    stop();
    final direction = velocity / speed;
    final start = _centre;
    _step = (travelled) {
      _centre = start - direction * travelled / _zoom;
      notifyListeners();
    };
    _motion.value = 0;
    _motion.animateWith(FrictionSimulation(_flingDrag, 0, speed));
  }

  /// Moves smoothly so [target] is in the centre, at [zoom] if given.
  void flyTo(Offset target, {double? zoom}) {
    stop();
    final fromCentre = _centre;
    final fromZoom = _zoom;
    final toZoom = (zoom ?? _zoom).clamp(minZoom, maxZoom);
    _step = (t) {
      final eased = Curves.easeInOutCubic.transform(t.clamp(0, 1));
      _centre = Offset.lerp(fromCentre, target, eased)!;
      // Zoom changes evenly in scale steps, not in raw value, so zooming
      // in and out feel equally fast.
      _zoom = fromZoom * math.pow(toZoom / fromZoom, eased).toDouble();
      notifyListeners();
    };
    _motion.value = 0;
    unawaited(_motion.animateTo(1, duration: flyDuration));
  }

  @override
  void dispose() {
    _motion.dispose();
    super.dispose();
  }
}
