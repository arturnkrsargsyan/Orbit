import 'package:material_ui/material_ui.dart';
import 'package:orbit/presentation/core/extensions/context_x.dart';
import 'package:orbit/presentation/core/theme/theme.dart';

/// One option of [SlidingSegments].
class SlidingSegment<T> {
  const SlidingSegment({required this.value, required this.label, this.icon});

  final T value;
  final String label;

  /// Left out where the labels need all the room (four options on a
  /// narrow phone).
  final IconData? icon;
}

/// Pick one of a few options: a soft track with a pill that slides under
/// the picked one. Calmer than Material's outlined segmented button,
/// and the movement shows what changed.
///
/// The track sizes itself from the row of options; the pill is laid over it
/// as a fraction of the width, so no intrinsic measuring is needed.
class SlidingSegments<T> extends StatelessWidget {
  const SlidingSegments({
    required this.segments,
    required this.selected,
    required this.onChanged,
    super.key,
  });

  final List<SlidingSegment<T>> segments;

  /// Null for none yet: the pill fades out, and slides in from the middle
  /// when something is picked.
  final T? selected;
  final ValueChanged<T> onChanged;

  /// Long enough to follow the pill, short enough not to wait for it.
  static const Duration _slide = Duration(milliseconds: 260);

  /// Gap between the track's edge and the pill.
  static const double _inset = OrbitSpacing.xs;

  /// A comfortable tap target: 48 with the track's inset on both sides.
  static const double _itemHeight = 40;

  static const double _iconSize = 18;

  /// Just enough lift for the pill to read as resting on the track.
  static const double _shadowBlur = 4;
  static const Offset _shadowOffset = Offset(0, 1);
  static const double _shadowOpacity = 0.08;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final count = segments.length;
    final index = segments.indexWhere((s) => s.value == selected);
    // -1 is the left edge, 1 the right; the pill is one option wide.
    final alignment = Alignment(
      count <= 1 || index < 0 ? 0 : -1 + 2 * index / (count - 1),
      0,
    );

    return Container(
      padding: const EdgeInsets.all(_inset),
      decoration: BoxDecoration(
        color: colors.surfaceMuted,
        borderRadius: OrbitRadii.pillAll,
      ),
      child: Stack(
        children: [
          Positioned.fill(
            child: AnimatedOpacity(
              opacity: index < 0 ? 0 : 1,
              duration: _slide,
              child: AnimatedAlign(
                alignment: alignment,
                duration: _slide,
                curve: Curves.easeInOutCubic,
                child: FractionallySizedBox(
                  widthFactor: 1 / count,
                  heightFactor: 1,
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      color: colors.surface,
                      borderRadius: OrbitRadii.pillAll,
                      boxShadow: [
                        BoxShadow(
                          color: colors.textPrimary.withValues(
                            alpha: _shadowOpacity,
                          ),
                          blurRadius: _shadowBlur,
                          offset: _shadowOffset,
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
          Row(
            children: [
              for (final segment in segments)
                Expanded(
                  child: _SegmentItem(
                    segment: segment,
                    isSelected: segment.value == selected,
                    height: _itemHeight,
                    iconSize: _iconSize,
                    duration: _slide,
                    onTap: () => onChanged(segment.value),
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

class _SegmentItem<T> extends StatelessWidget {
  const _SegmentItem({
    required this.segment,
    required this.isSelected,
    required this.height,
    required this.iconSize,
    required this.duration,
    required this.onTap,
  });

  final SlidingSegment<T> segment;
  final bool isSelected;
  final double height;
  final double iconSize;
  final Duration duration;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final color = isSelected ? colors.textPrimary : colors.textSecondary;
    return Semantics(
      button: true,
      selected: isSelected,
      inMutuallyExclusiveGroup: true,
      label: segment.label,
      excludeSemantics: true,
      child: InkWell(
        onTap: onTap,
        borderRadius: OrbitRadii.pillAll,
        child: SizedBox(
          height: height,
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              if (segment.icon case final icon?) ...[
                TweenAnimationBuilder<Color?>(
                  tween: ColorTween(end: color),
                  duration: duration,
                  builder: (_, value, _) =>
                      Icon(icon, size: iconSize, color: value),
                ),
                const SizedBox(width: OrbitSpacing.xs),
              ],
              Flexible(
                child: AnimatedDefaultTextStyle(
                  duration: duration,
                  style: (context.text.labelLarge ?? const TextStyle())
                      .copyWith(
                        color: color,
                        fontWeight: isSelected
                            ? FontWeight.w600
                            : FontWeight.w500,
                      ),
                  // Shrinks a little rather than cutting the word on the
                  // narrowest phones (four options at 320 wide).
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(segment.label, maxLines: 1),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
