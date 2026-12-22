import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';
import 'package:orbit/application/moods/quick_mood_performer/quick_mood_performer_cubit.dart';
import 'package:orbit/presentation/core/extensions/context_x.dart';
import 'package:orbit/presentation/core/theme/theme.dart';
import 'package:orbit/presentation/core/ui/widgets/score_picker.dart';
import 'package:orbit/presentation/today/widgets/quick_mood_saved_line.dart';
import 'package:orbit_core/orbit_core.dart';

/// The card at the top of Today. On today a tap on a number saves the mood
/// at once (vault: D052); on a past day the time isn't known, so
/// [onPickedPastDay] asks for it.
class QuickMoodLogger extends StatelessWidget {
  const QuickMoodLogger({
    required this.isToday,
    required this.onPickedPastDay,
    required this.onAddDetails,
    super.key,
  });

  /// On a past day the question is asked in the past tense.
  final bool isToday;
  final ValueChanged<Score> onPickedPastDay;

  /// Opens the mood just saved, to add its time, tags or a note.
  final ValueChanged<MoodEntry> onAddDetails;

  static const _lineDuration = Duration(milliseconds: 200);

  @override
  Widget build(BuildContext context) {
    final quick = context.read<QuickMoodPerformerCubit>();
    final latest = context.select<QuickMoodPerformerCubit, MoodEntry?>(
      (cubit) => cubit.state.saved,
    );
    final saved = isToday ? latest : null;
    return Card(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(
          OrbitSpacing.sm,
          OrbitSpacing.lg,
          OrbitSpacing.sm,
          OrbitSpacing.md,
        ),
        child: AnimatedSize(
          duration: _lineDuration,
          alignment: Alignment.topCenter,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: OrbitSpacing.sm,
                ),
                child: Text(
                  isToday
                      ? 'How are you feeling?'
                      : 'How did you feel that day?',
                  style: context.text.titleMedium,
                ),
              ),
              const SizedBox(height: OrbitSpacing.xs),
              ScorePicker(
                selected: saved?.score,
                // The line below takes the place of the words.
                showEnds: saved == null,
                onPicked: isToday
                    ? (score) => unawaited(quick.pick(score))
                    : onPickedPastDay,
              ),
              if (saved != null)
                QuickMoodSavedLine(
                  mood: saved,
                  onUndo: () => unawaited(quick.undo()),
                  onAddDetails: () => onAddDetails(saved),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
