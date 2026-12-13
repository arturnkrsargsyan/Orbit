import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';
import 'package:orbit/application/interactions/interaction_form_holder/interaction_form_holder_cubit.dart';
import 'package:orbit/application/tags/tags_watcher/tags_watcher_cubit.dart';
import 'package:orbit/presentation/core/ui/widgets/tag_chip_group.dart';
import 'package:orbit_core/orbit_core.dart';

/// Mistake or interaction tags as chips, wired to the interaction form.
class InteractionTagField extends StatelessWidget {
  const InteractionTagField({
    required this.kind,
    required this.title,
    required this.addLabel,
    required this.hint,
    super.key,
  });

  final TagKind kind;
  final String title;
  final String addLabel;

  /// Examples, shown while this kind has no tags yet.
  final String hint;

  @override
  Widget build(BuildContext context) {
    final tags = context.select<TagsWatcherCubit, List<Tag>>(
      (cubit) => cubit.state.maybeWhen(
        success: (tags) => tags[kind] ?? const [],
        orElse: () => const [],
      ),
    );
    final selected = context.select<InteractionFormHolderCubit, Set<String>>(
      (cubit) => cubit.state.tagIds,
    );
    final form = context.read<InteractionFormHolderCubit>();
    return TagChipGroup(
      title: title,
      tags: tags,
      selectedIds: selected,
      onToggle: form.toggleTag,
      onAdd: (label) => form.addTag(kind, label),
      addLabel: addLabel,
      emptyHint: hint,
    );
  }
}
