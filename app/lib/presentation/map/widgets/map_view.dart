import 'dart:math' as math;

import 'package:flutter/gestures.dart';
import 'package:material_ui/material_ui.dart';
import 'package:orbit/presentation/core/theme/theme.dart';
import 'package:orbit/presentation/map/widgets/map_areas.dart';
import 'package:orbit/presentation/map/widgets/map_camera.dart';
import 'package:orbit/presentation/map/widgets/map_painter.dart';
import 'package:orbit/presentation/map/widgets/map_stars.dart';
import 'package:orbit/presentation/map/widgets/map_style.dart';
import 'package:orbit/presentation/map/widgets/map_texts.dart';
import 'package:orbit_core/orbit_core.dart';

/// The map you travel across (vault: D037): drag to move, pinch or scroll
/// to zoom, throw to coast. When people are added or move, their dots
/// slide to their new places instead of jumping.
class MapView extends StatefulWidget {
  const MapView({required this.map, required this.layout, super.key});

  final PeopleMap map;
  final MapLayout layout;

  @override
  State<MapView> createState() => _MapViewState();
}

class _MapViewState extends State<MapView> with TickerProviderStateMixin {
  /// How long dots take to slide to a new layout.
  static const Duration _settleDuration = Duration(milliseconds: 400);

  /// Zoom change per pixel of mouse-wheel scroll: one notch (about 100
  /// pixels) zooms by about a sixth.
  static const double _wheelZoomRate = 0.0015;

  late final MapCamera _camera = MapCamera(vsync: this);
  late final AnimationController _settle = AnimationController(
    vsync: this,
    duration: _settleDuration,
    value: 1,
  );
  late final Listenable _repaint = Listenable.merge([_camera, _settle]);
  final MapStars _stars = MapStars.generate();

  /// Where dots were when the layout last changed.
  Map<String, MapSpot> _from = const {};
  MapStyle? _style;
  MapTexts? _texts;
  late MapAreas _areas = MapAreas(widget.map);

  double _zoomAtStart = MapCamera.homeZoom;

  /// Whether the gesture under way used two fingers: a pinch ends
  /// without a fling.
  bool _pinched = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final style = MapStyle.of(context);
    if (style != _style) {
      _style = style;
      _resetTexts();
    }
  }

  @override
  void didUpdateWidget(MapView oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.map != widget.map) {
      _resetTexts();
      _areas = MapAreas(widget.map);
    }
    if (oldWidget.layout != widget.layout) {
      _from = {
        for (final person in oldWidget.map.people)
          person.id: _spotIn(oldWidget.layout, person.id),
      };
      _settle.forward(from: 0);
    }
  }

  void _resetTexts() {
    _texts?.dispose();
    _texts = MapTexts(widget.map, _style!);
  }

  /// Where [id]'s dot is now while sliding from [_from] to [layout].
  MapSpot _spotIn(MapLayout layout, String id) {
    final to = layout.spots[id]!;
    final from = _from[id];
    if (from == null || _settle.isCompleted) return to;
    final t = Curves.easeOutCubic.transform(_settle.value);
    double lerp(double a, double b) => a + (b - a) * t;
    return MapSpot(
      x: lerp(from.x, to.x),
      y: lerp(from.y, to.y),
      radius: lerp(from.radius, to.radius),
    );
  }

  void _onScaleStart(ScaleStartDetails details) {
    _camera.stop();
    _zoomAtStart = _camera.zoom;
    _pinched = false;
  }

  void _onScaleUpdate(ScaleUpdateDetails details) {
    _camera.panBy(details.focalPointDelta);
    if (details.pointerCount > 1) {
      _pinched = true;
      _camera.zoomTo(
        _zoomAtStart * details.scale,
        focal: details.localFocalPoint,
      );
    }
  }

  void _onScaleEnd(ScaleEndDetails details) {
    if (!_pinched) _camera.fling(details.velocity.pixelsPerSecond);
  }

  void _onPointerSignal(PointerSignalEvent event) {
    if (event is! PointerScrollEvent) return;
    _camera
      ..stop()
      ..zoomTo(
        _camera.zoom * math.exp(-event.scrollDelta.dy * _wheelZoomRate),
        focal: event.localPosition,
      );
  }

  @override
  void dispose() {
    _camera.dispose();
    _settle.dispose();
    _texts?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final count = widget.map.people.length;
    return ClipRect(
      child: LayoutBuilder(
        builder: (context, constraints) {
          _camera.viewSize = constraints.biggest;
          return Stack(
            children: [
              Positioned.fill(
                child: Listener(
                  onPointerSignal: _onPointerSignal,
                  child: GestureDetector(
                    onScaleStart: _onScaleStart,
                    onScaleUpdate: _onScaleUpdate,
                    onScaleEnd: _onScaleEnd,
                    child: Semantics(
                      label:
                          'Map of $count ${count == 1 ? 'person' : 'people'} '
                          'around you',
                      child: CustomPaint(
                        size: Size.infinite,
                        painter: MapPainter(
                          map: widget.map,
                          layout: widget.layout,
                          spotOf: (id) => _spotIn(widget.layout, id),
                          camera: _camera,
                          style: _style!,
                          texts: _texts!,
                          areas: _areas,
                          stars: _stars,
                          repaint: _repaint,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
              Positioned(
                right: OrbitSpacing.lg,
                bottom: OrbitSpacing.lg,
                child: IconButton.filledTonal(
                  tooltip: 'Back to me',
                  icon: const Icon(Icons.my_location),
                  onPressed: () =>
                      _camera.flyTo(Offset.zero, zoom: MapCamera.homeZoom),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}
