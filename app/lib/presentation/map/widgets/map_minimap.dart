import 'package:material_ui/material_ui.dart';
import 'package:orbit/presentation/core/extensions/context_x.dart';
import 'package:orbit/presentation/core/theme/theme.dart';
import 'package:orbit/presentation/map/widgets/map_camera.dart';
import 'package:orbit/presentation/map/widgets/map_style.dart';
import 'package:orbit_core/orbit_core.dart';

/// The whole map small in a corner, with the part on screen outlined
/// (vault: D037). Tap or drag on it to go there. Out of the way while the
/// whole map already fits on screen.
class MapMinimap extends StatelessWidget {
  const MapMinimap({
    required this.map,
    required this.layout,
    required this.camera,
    required this.style,
    required this.matching,
    super.key,
  });

  /// Big enough to make out groups, small enough to leave the corner of
  /// a phone screen to the map.
  static const double size = 96;

  static const Duration _fade = Duration(milliseconds: 200);

  final PeopleMap map;
  final MapLayout layout;
  final MapCamera camera;
  final MapStyle style;

  /// Who the filter lets stand out; null without a filter. The rest fade
  /// here too, so the minimap shows where the matches are.
  final Set<String>? matching;

  /// Everyone and you, with room for the biggest dot.
  Rect get _world {
    var world = Rect.fromCircle(
      center: Offset.zero,
      radius: MapLayout.youRadius,
    );
    for (final spot in layout.spots.values) {
      world = world.expandToInclude(
        Rect.fromCircle(center: Offset(spot.x, spot.y), radius: spot.radius),
      );
    }
    return world.inflate(MapLayout.maxDotRadius);
  }

  @override
  Widget build(BuildContext context) {
    final world = _world;
    final scale = size / world.longestSide;
    Offset toWorld(Offset local) =>
        world.center + (local - const Offset(size / 2, size / 2)) / scale;

    return ListenableBuilder(
      listenable: camera,
      builder: (context, child) {
        final everythingShows =
            camera.visibleWorld.contains(world.topLeft) &&
            camera.visibleWorld.contains(world.bottomRight);
        return IgnorePointer(
          ignoring: everythingShows,
          child: AnimatedOpacity(
            opacity: everythingShows ? 0 : 1,
            duration: _fade,
            child: child,
          ),
        );
      },
      child: Semantics(
        label: 'Minimap. Tap to go to that part of the map',
        child: MouseRegion(
          cursor: SystemMouseCursors.click,
          child: GestureDetector(
            onTapUp: (details) => camera.flyTo(toWorld(details.localPosition)),
            onPanUpdate: (details) =>
                camera.centreOn(toWorld(details.localPosition)),
            child: Container(
              width: size,
              height: size,
              decoration: BoxDecoration(
                color: context.colors.surface.withValues(
                  alpha: _surfaceOpacity,
                ),
                borderRadius: OrbitRadii.mdAll,
                border: Border.all(color: context.colors.border),
              ),
              child: ClipRRect(
                borderRadius: OrbitRadii.mdAll,
                child: CustomPaint(
                  painter: _MinimapPainter(
                    map: map,
                    layout: layout,
                    camera: camera,
                    style: style,
                    matching: matching,
                    world: world,
                    scale: scale,
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  /// See-through enough to hint at the map behind it.
  static const double _surfaceOpacity = 0.9;
}

class _MinimapPainter extends CustomPainter {
  _MinimapPainter({
    required this.map,
    required this.layout,
    required this.camera,
    required this.style,
    required this.matching,
    required this.world,
    required this.scale,
  }) : super(repaint: camera);

  /// Faded people on the minimap: still there, clearly not the point.
  static const double _fadedOpacity = 0.2;

  /// Dots are points here: sizes would be under a pixel apart.
  static const double _dotRadius = 1.5;
  static const double _youRadius = 2.5;
  static const double _viewWidth = 1.5;

  final PeopleMap map;
  final MapLayout layout;
  final MapCamera camera;
  final MapStyle style;
  final Set<String>? matching;
  final Rect world;
  final double scale;

  @override
  void paint(Canvas canvas, Size size) {
    Offset toLocal(Offset point) =>
        (point - world.center) * scale + size.center(Offset.zero);

    for (final person in map.people) {
      final spot = layout.spots[person.id];
      if (spot == null) continue;
      final dot = style.dotOf(person);
      final stands = matching?.contains(person.id) ?? true;
      canvas.drawCircle(
        toLocal(Offset(spot.x, spot.y)),
        _dotRadius,
        Paint()..color = stands ? dot : dot.withValues(alpha: _fadedOpacity),
      );
    }
    canvas
      ..drawCircle(toLocal(Offset.zero), _youRadius, Paint()..color = style.you)
      ..drawRect(
        Rect.fromPoints(
          toLocal(camera.visibleWorld.topLeft),
          toLocal(camera.visibleWorld.bottomRight),
        ),
        Paint()
          ..color = style.you
          ..style = PaintingStyle.stroke
          ..strokeWidth = _viewWidth,
      );
  }

  @override
  bool shouldRepaint(_MinimapPainter oldDelegate) =>
      oldDelegate.map != map ||
      oldDelegate.layout != layout ||
      oldDelegate.style != style ||
      oldDelegate.matching != matching;
}
