import 'package:material_ui/material_ui.dart';
import 'package:orbit/presentation/core/extensions/context_x.dart';
import 'package:orbit/presentation/core/theme/theme.dart';
import 'package:orbit/presentation/insights/utils/locked_insight.dart';

/// An insight that isn't shown yet, in its place: a slim greyed row with
/// what it needs and how far along it is (Stage 09 answers).
class LockedInsightRow extends StatelessWidget {
  const LockedInsightRow({required this.locked, super.key});

  final LockedInsight locked;

  static const double _iconSize = 18;

  /// Thin: a hint of progress, not a goal to chase.
  static const double _barHeight = 4;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final progress = locked.progress;
    return Semantics(
      container: true,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: OrbitSpacing.xs),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(
              Icons.lock_outline,
              size: _iconSize,
              color: colors.textSecondary,
            ),
            const SizedBox(width: OrbitSpacing.sm),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    locked.title,
                    style: context.text.bodyMedium?.copyWith(
                      color: colors.textSecondary,
                    ),
                  ),
                  Text(
                    locked.needs,
                    style: context.text.bodySmall?.copyWith(
                      color: colors.textSecondary,
                    ),
                  ),
                  if (progress != null) ...[
                    const SizedBox(height: OrbitSpacing.sm),
                    ClipRRect(
                      borderRadius: OrbitRadii.pillAll,
                      child: LinearProgressIndicator(
                        value: progress,
                        minHeight: _barHeight,
                        color: colors.accent,
                        backgroundColor: colors.surfaceMuted,
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
