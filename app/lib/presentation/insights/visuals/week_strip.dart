import 'package:material_ui/material_ui.dart';
import 'package:orbit/presentation/core/extensions/context_x.dart';
import 'package:orbit/presentation/core/theme/theme.dart';

/// A square per week, oldest first, deeper in [color] the more often
/// something happened that week; empty weeks stay faint.
class WeekStrip extends StatelessWidget {
  const WeekStrip({required this.counts, required this.color, super.key});

  final List<int> counts;
  final Color color;

  static const double _height = 12;
  static const double _gap = 3;

  /// One time already shows clearly; the most in any week is full colour.
  static const double _lightest = 0.35;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final most = counts.fold(0, (a, b) => a > b ? a : b);
    return Semantics(
      label: 'Weekly, oldest first: ${counts.join(', ')}',
      excludeSemantics: true,
      child: Row(
        children: [
          for (final (i, count) in counts.indexed) ...[
            if (i > 0) const SizedBox(width: _gap),
            Expanded(
              child: Container(
                height: _height,
                decoration: BoxDecoration(
                  borderRadius: const BorderRadius.all(
                    Radius.circular(OrbitSpacing.xxs),
                  ),
                  color: count == 0
                      ? colors.surfaceMuted
                      : color.withValues(
                          alpha: _lightest + (1 - _lightest) * count / most,
                        ),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
