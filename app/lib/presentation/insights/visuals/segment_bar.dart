import 'package:material_ui/material_ui.dart';
import 'package:orbit/presentation/core/extensions/context_x.dart';
import 'package:orbit/presentation/core/theme/theme.dart';

/// One coloured stretch of a [SegmentBar], as a share of its width.
typedef BarSegment = ({double share, Color color});

/// A thin horizontal bar: coloured stretches from the left over a faint
/// track, and optional upright markers (a target, a usual). Drift, closer
/// wishes and per-person shares use it.
class SegmentBar extends StatelessWidget {
  const SegmentBar({
    required this.segments,
    this.markers = const [],
    super.key,
  });

  final List<BarSegment> segments;

  /// Shares of the width where a marker stands.
  final List<double> markers;

  static const double height = 8;
  static const double _markerWidth = 3;

  /// Markers stand a little above and below the bar, to read as a line.
  static const double _markerOverhang = 4;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return SizedBox(
      height: height + 2 * _markerOverhang,
      child: LayoutBuilder(
        builder: (context, constraints) {
          final width = constraints.maxWidth;
          var left = 0.0;
          return Stack(
            children: [
              Positioned(
                left: 0,
                right: 0,
                top: _markerOverhang,
                height: height,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    color: colors.surfaceMuted,
                    borderRadius: OrbitRadii.pillAll,
                  ),
                ),
              ),
              for (final segment in segments)
                Builder(
                  builder: (context) {
                    final share = segment.share.clamp(0.0, 1.0 - left);
                    final start = left;
                    left += share;
                    return Positioned(
                      left: start * width,
                      width: share * width,
                      top: _markerOverhang,
                      height: height,
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          color: segment.color,
                          borderRadius: OrbitRadii.pillAll,
                        ),
                      ),
                    );
                  },
                ),
              for (final marker in markers)
                Positioned(
                  left: (marker.clamp(0.0, 1.0) * width - _markerWidth / 2)
                      .clamp(0.0, width - _markerWidth),
                  width: _markerWidth,
                  top: 0,
                  bottom: 0,
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      color: colors.textPrimary,
                      borderRadius: OrbitRadii.pillAll,
                    ),
                  ),
                ),
            ],
          );
        },
      ),
    );
  }
}
