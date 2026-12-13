import 'package:material_ui/material_ui.dart';
import 'package:orbit/presentation/core/extensions/context_x.dart';
import 'package:orbit/presentation/core/theme/theme.dart';

/// A number that matters, big, with its label and an optional change chip
/// (Stage 09 9e: numbers first, words second).
class KpiTile extends StatelessWidget {
  const KpiTile({
    required this.label,
    required this.value,
    this.chip,
    super.key,
  });

  final String label;
  final String value;
  final Widget? chip;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: colors.surfaceMuted,
        borderRadius: OrbitRadii.mdAll,
      ),
      child: Padding(
        padding: const EdgeInsets.all(OrbitSpacing.md),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              label,
              style: context.text.labelMedium?.copyWith(
                color: colors.textSecondary,
              ),
            ),
            const SizedBox(height: OrbitSpacing.xxs),
            Wrap(
              spacing: OrbitSpacing.sm,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                Text(
                  value,
                  style: context.text.headlineSmall?.copyWith(
                    fontWeight: FontWeight.w600,
                  ),
                ),
                ?chip,
              ],
            ),
          ],
        ),
      ),
    );
  }
}

/// Tiles two per row, each half the width: a grid without measuring.
class KpiGrid extends StatelessWidget {
  const KpiGrid({required this.tiles, super.key});

  final List<Widget> tiles;

  static const double _gap = OrbitSpacing.sm;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final width = (constraints.maxWidth - _gap) / 2;
        return Wrap(
          spacing: _gap,
          runSpacing: _gap,
          children: [
            for (final tile in tiles) SizedBox(width: width, child: tile),
          ],
        );
      },
    );
  }
}
