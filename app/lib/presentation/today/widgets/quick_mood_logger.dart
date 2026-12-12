import 'package:material_ui/material_ui.dart';
import 'package:orbit/presentation/core/extensions/context_x.dart';
import 'package:orbit/presentation/core/theme/theme.dart';
import 'package:orbit/presentation/core/ui/widgets/mood_scale_picker.dart';
import 'package:orbit_core/orbit_core.dart';

/// The card at the top of Today: tap a number to start logging a mood.
class QuickMoodLogger extends StatelessWidget {
  const QuickMoodLogger({
    required this.isToday,
    required this.onPicked,
    super.key,
  });

  /// On a past day the question is asked in the past tense.
  final bool isToday;
  final ValueChanged<Score> onPicked;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(
          OrbitSpacing.sm,
          OrbitSpacing.lg,
          OrbitSpacing.sm,
          OrbitSpacing.md,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: OrbitSpacing.sm),
              child: Text(
                isToday ? 'How are you feeling?' : 'How did you feel that day?',
                style: context.text.titleMedium,
              ),
            ),
            const SizedBox(height: OrbitSpacing.xs),
            MoodScalePicker(onPicked: onPicked),
          ],
        ),
      ),
    );
  }
}
