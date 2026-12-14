import 'package:material_ui/material_ui.dart';
import 'package:orbit/presentation/core/extensions/context_x.dart';
import 'package:orbit/presentation/core/theme/theme.dart';

/// One fact on the person card: an icon and a few words on a wash of the
/// colour the fact has on the map, so the card reads at a glance.
class MapFactPill extends StatelessWidget {
  const MapFactPill({
    required this.icon,
    required this.label,
    required this.color,
    super.key,
  });

  /// Enough of [color] behind the words to tint the pill, not so much
  /// the words stop reading.
  static const double _washOpacity = 0.16;

  /// The words lean toward the text colour: the colour still shows, and
  /// a pale tone stays readable on a light card.
  static const double _textTowardPrimary = 0.4;

  static const double _iconSize = 16;

  final IconData icon;
  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        color: color.withValues(alpha: _washOpacity),
        borderRadius: OrbitRadii.pillAll,
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: OrbitSpacing.sm,
          vertical: OrbitSpacing.xs,
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: _iconSize, color: color),
            const SizedBox(width: OrbitSpacing.xs),
            Flexible(
              child: Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: context.text.labelMedium?.copyWith(
                  fontWeight: FontWeight.w600,
                  color: Color.lerp(
                    color,
                    context.colors.textPrimary,
                    _textTowardPrimary,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
