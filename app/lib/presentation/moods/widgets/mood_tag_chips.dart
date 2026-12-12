import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';
import 'package:orbit/application/moods/mood_form_holder/mood_form_holder_cubit.dart';
import 'package:orbit/application/moods/mood_tags_watcher/mood_tags_watcher_cubit.dart';
import 'package:orbit/presentation/core/ui/widgets/tag_chip_group.dart';
import 'package:orbit_core/orbit_core.dart';

/// The mood sheet's tags: the shared chip group, wired to the mood cubits.
class MoodTagChips extends StatelessWidget {
  const MoodTagChips({super.key});

  @override
  Widget build(BuildContext context) {
    final tags = context.select<MoodTagsWatcherCubit, List<Tag>>(
      (cubit) => cubit.state.maybeWhen(
        success: (tags) => tags,
        orElse: () => const [],
      ),
    );
    final selected = context.select<MoodFormHolderCubit, Set<String>>(
      (cubit) => cubit.state.tagIds,
    );
    final form = context.read<MoodFormHolderCubit>();
    return TagChipGroup(
      title: 'Tags',
      tags: tags,
      selectedIds: selected,
      onToggle: form.toggleTag,
      onAdd: form.addTag,
      emptyHint: 'Words like tired or calm. They help Insights later.',
    );
  }
}
