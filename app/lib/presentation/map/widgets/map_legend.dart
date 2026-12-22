import 'package:material_ui/material_ui.dart';
import 'package:orbit/presentation/core/extensions/context_x.dart';
import 'package:orbit/presentation/core/theme/theme.dart';
import 'package:orbit/presentation/insights/widgets/color_dot.dart';
import 'package:orbit/presentation/map/widgets/map_style.dart';
import 'package:orbit_core/orbit_core.dart';

/// What the map's colours, sizes and distances mean (vault: D055), in a
/// corner. Closed, it's only a round "i".
class MapLegend extends StatelessWidget {
  const MapLegend({
    required this.style,
    required this.open,
    required this.onChanged,
    super.key,
  });

  final MapStyle style;
  final bool open;
  final ValueChanged<bool> onChanged;

  /// See-through enough to hint at the map behind it, like the minimap.
  static const double _surfaceOpacity = 0.9;

  static const double _closeIconSize = 18;

  @override
  Widget build(BuildContext context) {
    if (!open) {
      return IconButton.filledTonal(
        tooltip: 'What the map shows',
        icon: const Icon(Icons.info_outline),
        onPressed: () => onChanged(true),
      );
    }
    final colors = context.colors;
    return Material(
      color: colors.surface.withValues(alpha: _surfaceOpacity),
      shape: RoundedRectangleBorder(
        borderRadius: OrbitRadii.mdAll,
        side: BorderSide(color: colors.border),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Flexible(
            // Read as one item, apart from whatever else is on the map.
            child: Semantics(
              container: true,
              child: Padding(
                padding: const EdgeInsets.only(
                  left: OrbitSpacing.md,
                  top: OrbitSpacing.md,
                  bottom: OrbitSpacing.md,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  spacing: OrbitSpacing.xs,
                  children: [
                    _LegendRow(
                      mark: ColorDot(color: style.liftColor(Lift.lifts)),
                      text: 'Lifts you',
                    ),
                    _LegendRow(
                      mark: ColorDot(color: style.liftColor(Lift.drains)),
                      text: 'Drains you',
                    ),
                    _LegendRow(
                      mark: ColorDot(color: style.liftColor(null)),
                      text: 'Not sure yet',
                    ),
                    const _LegendRow(text: 'Bigger: met often'),
                    const _LegendRow(text: 'Nearer you: closer'),
                  ],
                ),
              ),
            ),
          ),
          IconButton(
            tooltip: 'Close legend',
            iconSize: _closeIconSize,
            icon: const Icon(Icons.close),
            onPressed: () => onChanged(false),
          ),
        ],
      ),
    );
  }
}

/// One meaning; the colours have a dot of theirs in front, and the rest
/// line up with them.
class _LegendRow extends StatelessWidget {
  const _LegendRow({required this.text, this.mark});

  final Widget? mark;
  final String text;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      spacing: OrbitSpacing.sm,
      children: [
        SizedBox(width: ColorDot.size, child: mark),
        Flexible(child: Text(text, style: context.text.labelMedium)),
      ],
    );
  }
}
