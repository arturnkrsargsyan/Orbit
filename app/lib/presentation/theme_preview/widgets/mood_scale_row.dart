import 'package:material_ui/material_ui.dart';
import 'package:orbit/presentation/core/extensions/context_x.dart';
import 'package:orbit/presentation/core/theme/theme.dart';

/// The ten mood colours as tappable-looking numbers.
class MoodScaleRow extends StatelessWidget {
  const MoodScaleRow({super.key});

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Row(
      children: [
        for (var score = 1; score <= 10; score++) ...[
          if (score > 1) const SizedBox(width: OrbitSpacing.xs),
          Expanded(
            child: AspectRatio(
              aspectRatio: 1,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  color: colors.mood(score),
                  borderRadius: OrbitRadii.mdAll,
                ),
                child: Center(
                  child: Text(
                    '$score',
                    style: context.text.titleSmall?.copyWith(
                      color: colors.onMood(score),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ],
    );
  }
}
