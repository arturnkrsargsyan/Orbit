import 'package:material_ui/material_ui.dart';
import 'package:orbit/presentation/core/extensions/context_x.dart';
import 'package:orbit/presentation/core/theme/theme.dart';

/// Which welcome page is showing: the current dot grows into a pill.
class PageDots extends StatelessWidget {
  const PageDots({required this.count, required this.current, super.key});

  final int count;
  final int current;

  static const double _dot = 8;
  static const double _currentWidth = 24;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Semantics(
      label: 'Page ${current + 1} of $count',
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (var i = 0; i < count; i++)
            AnimatedContainer(
              duration: Durations.medium2,
              curve: Curves.easeOutCubic,
              margin: const EdgeInsets.symmetric(horizontal: OrbitSpacing.xs),
              width: i == current ? _currentWidth : _dot,
              height: _dot,
              decoration: BoxDecoration(
                color: i == current ? colors.accent : colors.border,
                borderRadius: OrbitRadii.pillAll,
              ),
            ),
        ],
      ),
    );
  }
}
