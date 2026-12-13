import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';
import 'package:orbit/application/interactions/interaction_form_holder/interaction_form_holder_cubit.dart';
import 'package:orbit/application/moods/mood_tags_watcher/mood_tags_watcher_cubit.dart';
import 'package:orbit/presentation/core/extensions/context_x.dart';
import 'package:orbit/presentation/core/theme/theme.dart';
import 'package:orbit/presentation/core/ui/utils/soft_counter.dart';
import 'package:orbit/presentation/core/ui/widgets/score_picker.dart';
import 'package:orbit/presentation/core/ui/widgets/tag_chip_group.dart';
import 'package:orbit_core/orbit_core.dart';

/// "Mood after": closed until wanted, so a quick log stays short. Open, it
/// is a normal mood (score, mood tags, note) saved with the interaction and
/// shown on the day like any mood (vault: Mood log).
class MoodAfterSection extends StatelessWidget {
  const MoodAfterSection({required this.note, super.key});

  /// Owned by the form screen, which keeps the controllers for every field.
  final TextEditingController note;

  @override
  Widget build(BuildContext context) {
    final form = context.read<InteractionFormHolderCubit>();
    final isOpen = context.select<InteractionFormHolderCubit, bool>(
      (cubit) => cubit.state.showsMoodAfter,
    );

    return AnimatedSize(
      duration: const Duration(milliseconds: 200),
      alignment: Alignment.topCenter,
      child: isOpen
          ? _OpenMoodAfter(note: note)
          : Align(
              alignment: Alignment.centerLeft,
              child: OutlinedButton.icon(
                onPressed: form.showMoodAfter,
                icon: const Icon(Icons.add),
                label: const Text('Add mood after'),
              ),
            ),
    );
  }
}

class _OpenMoodAfter extends StatelessWidget {
  const _OpenMoodAfter({required this.note});

  final TextEditingController note;

  @override
  Widget build(BuildContext context) {
    final form = context.read<InteractionFormHolderCubit>();
    final score = context.select<InteractionFormHolderCubit, Score?>(
      (cubit) => cubit.state.moodScore,
    );
    final selectedTags = context
        .select<InteractionFormHolderCubit, Set<String>>(
          (cubit) => cubit.state.moodTagIds,
        );
    final tags = context.select<MoodTagsWatcherCubit, List<Tag>>(
      (cubit) => cubit.state.maybeWhen(
        success: (tags) => tags,
        orElse: () => const [],
      ),
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                'How did you feel afterwards?',
                style: context.text.labelLarge?.copyWith(
                  color: context.colors.textSecondary,
                ),
              ),
            ),
            TextButton(
              onPressed: () {
                note.clear();
                form.removeMoodAfter();
              },
              child: const Text('Remove'),
            ),
          ],
        ),
        ScorePicker(
          selected: score,
          name: 'Mood after',
          onPicked: form.setMoodScore,
        ),
        const SizedBox(height: OrbitSpacing.lg),
        TagChipGroup(
          title: 'Mood tags',
          tags: tags,
          selectedIds: selectedTags,
          onToggle: form.toggleMoodTag,
          onAdd: form.addMoodTag,
          emptyHint: 'Words like tired or calm. They help Insights later.',
        ),
        const SizedBox(height: OrbitSpacing.lg),
        TextField(
          controller: note,
          minLines: 1,
          maxLines: 4,
          maxLength: InteractionFormHolderCubit.textMaxLength,
          textCapitalization: TextCapitalization.sentences,
          onChanged: form.setMoodNote,
          buildCounter: softCounter,
          decoration: const InputDecoration(labelText: 'Mood note'),
        ),
      ],
    );
  }
}
