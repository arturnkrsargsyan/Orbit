import 'package:material_ui/material_ui.dart';
import 'package:orbit/presentation/core/extensions/context_x.dart';
import 'package:orbit/presentation/core/theme/theme.dart';
import 'package:orbit_core/orbit_core.dart';

/// "Saved 7 at 14:05", with Undo and Add details: what a tap on a number
/// just did, and the way back (vault: D052).
class QuickMoodSavedLine extends StatelessWidget {
  const QuickMoodSavedLine({
    required this.mood,
    required this.onUndo,
    required this.onAddDetails,
    super.key,
  });

  final MoodEntry mood;
  final VoidCallback onUndo;
  final VoidCallback onAddDetails;

  /// Tighter than usual at the sides, so the line fits a 320 phone. The
  /// height, and with it the tap area, stays.
  static final ButtonStyle _buttonStyle = TextButton.styleFrom(
    padding: const EdgeInsets.symmetric(horizontal: OrbitSpacing.sm),
    minimumSize: Size.zero,
  );

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(left: OrbitSpacing.sm),
    child: Wrap(
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        Semantics(
          // Read out when it appears: nothing else says the tap worked.
          liveRegion: true,
          child: Text(
            'Saved ${mood.score.value} at '
            '${context.formatTime(mood.moment.wallTime)}',
            style: context.text.labelMedium?.copyWith(
              color: context.colors.textSecondary,
            ),
          ),
        ),
        TextButton(
          style: _buttonStyle,
          onPressed: onUndo,
          child: const Text('Undo'),
        ),
        TextButton(
          style: _buttonStyle,
          onPressed: onAddDetails,
          child: const Text('Add details'),
        ),
      ],
    ),
  );
}
