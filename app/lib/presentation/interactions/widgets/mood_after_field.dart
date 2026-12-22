import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';
import 'package:orbit/application/interactions/interaction_form_holder/interaction_form_holder_cubit.dart';
import 'package:orbit/presentation/core/extensions/context_x.dart';
import 'package:orbit/presentation/core/theme/theme.dart';
import 'package:orbit/presentation/core/ui/widgets/score_picker.dart';
import 'package:orbit/presentation/interactions/widgets/recent_mood_offer.dart';
import 'package:orbit/presentation/moods/mood_sheet.dart';

/// "How do you feel now?": the mood saved with the interaction, as a number
/// only (vault: D052). It is what "lifts you / drains you" is worked out
/// from, so it sits in plain view. A mood logged minutes ago is offered
/// instead of asking twice.
class MoodAfterField extends StatelessWidget {
  const MoodAfterField({super.key});

  /// The mood's tags and note live in its own sheet. Today shows a mood
  /// after inside its interaction, so this is the way to it.
  Future<void> _openMood(BuildContext context) async {
    final form = context.read<InteractionFormHolderCubit>();
    final mood = form.state.savedMood;
    if (mood == null) return;
    final result = await showMoodSheet(
      context,
      // With the number as picked here, saved or not.
      entry: mood.copyWith(score: form.state.moodScore ?? mood.score),
    );
    switch (result) {
      case MoodSaved(:final entry):
        form.savedMoodChanged(entry);
      case MoodDeleted():
        form.savedMoodChanged(null);
      case null:
        break;
    }
  }

  @override
  Widget build(BuildContext context) {
    final form = context.watch<InteractionFormHolderCubit>();
    final state = form.state;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                state.asksAboutNow
                    ? 'How do you feel now?'
                    : 'How did you feel afterwards?',
                style: context.text.labelLarge?.copyWith(
                  color: context.colors.textSecondary,
                ),
              ),
            ),
            if (state.savedMood != null)
              TextButton(
                onPressed: () => unawaited(_openMood(context)),
                child: const Text('Tags and note'),
              ),
          ],
        ),
        const SizedBox(height: OrbitSpacing.xs),
        if (state.recentMood case final mood?
            when state.offersRecentMood || state.usesRecentMood)
          RecentMoodOffer(
            mood: mood,
            isUsed: state.usesRecentMood,
            onUse: form.useRecentMood,
          ),
        ScorePicker(
          selected: state.shownMoodScore,
          name: 'Mood after',
          onPicked: form.setMoodScore,
        ),
      ],
    );
  }
}
