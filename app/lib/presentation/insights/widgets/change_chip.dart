import 'package:material_ui/material_ui.dart';
import 'package:orbit/presentation/core/extensions/context_x.dart';
import 'package:orbit/presentation/core/theme/theme.dart';
import 'package:orbit/presentation/insights/utils/insight_colors.dart';

/// "▲ 0.6" in the "better" colour or "▼ 2" in the "worse" one: a change at a
/// glance. Grey when there was no change.
class ChangeChip extends StatelessWidget {
  const ChangeChip({
    required this.change,
    this.decimals = 1,
    this.higherIsBetter = true,
    super.key,
  });

  final double change;
  final int decimals;

  /// False for counts where more is worse (mistakes).
  final bool higherIsBetter;

  static const double _iconSize = 14;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final rounded = double.parse(change.toStringAsFixed(decimals));
    final tone = rounded == 0
        ? colors.textSecondary
        : (rounded > 0) == higherIsBetter
        ? InsightColors.good(colors)
        : InsightColors.bad(colors);
    return DecoratedBox(
      decoration: BoxDecoration(
        color: InsightColors.wash(tone),
        borderRadius: OrbitRadii.pillAll,
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: OrbitSpacing.sm,
          vertical: OrbitSpacing.xxs,
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              rounded == 0
                  ? Icons.remove
                  : rounded > 0
                  ? Icons.arrow_upward
                  : Icons.arrow_downward,
              size: _iconSize,
              color: tone,
            ),
            const SizedBox(width: OrbitSpacing.xxs),
            Text(
              rounded.abs().toStringAsFixed(decimals),
              style: context.text.labelMedium?.copyWith(
                color: colors.textPrimary,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
