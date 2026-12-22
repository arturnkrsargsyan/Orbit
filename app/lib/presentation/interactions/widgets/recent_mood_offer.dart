import 'package:material_ui/material_ui.dart';
import 'package:orbit/presentation/core/extensions/context_x.dart';
import 'package:orbit/presentation/core/theme/theme.dart';
import 'package:orbit_core/orbit_core.dart';

/// "Use your 7 from 19:40": a mood logged just before the interaction was,
/// offered as the mood after it (vault: D052). Without this it would count
/// as the mood *before*.
class RecentMoodOffer extends StatelessWidget {
  const RecentMoodOffer({
    required this.mood,
    required this.isUsed,
    required this.onUse,
    super.key,
  });

  final MoodEntry mood;

  /// Taken: says so instead of offering.
  final bool isUsed;
  final VoidCallback onUse;

  @override
  Widget build(BuildContext context) {
    final what =
        'your ${mood.score.value} from '
        '${context.formatTime(mood.moment.wallTime)}';
    return Padding(
      padding: const EdgeInsets.only(bottom: OrbitSpacing.xs),
      child: isUsed
          ? Text(
              'Using $what',
              style: context.text.labelMedium?.copyWith(
                color: context.colors.accent,
              ),
            )
          : OutlinedButton(onPressed: onUse, child: Text('Use $what')),
    );
  }
}
