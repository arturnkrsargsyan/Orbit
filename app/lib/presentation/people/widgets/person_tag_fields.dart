import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';
import 'package:orbit/application/people/person_form_holder/person_form_holder_cubit.dart';
import 'package:orbit/application/tags/tags_watcher/tags_watcher_cubit.dart';
import 'package:orbit/presentation/core/ui/widgets/tag_chip_group.dart';
import 'package:orbit/presentation/tags/utils/tag_kind_labels.dart';
import 'package:orbit_core/orbit_core.dart';

/// One kind of person tag (groups, roles, feelings, traits, interests or
/// appearance) as chips, wired to the form. Its words are the ones Settings uses.
class PersonTagField extends StatelessWidget {
  const PersonTagField({required this.kind, this.title, super.key});

  final TagKind kind;

  /// Instead of the kind's own name, where the form has room for more.
  final String? title;

  @override
  Widget build(BuildContext context) {
    final tags = context.select<TagsWatcherCubit, List<Tag>>(
      (cubit) => cubit.state.maybeWhen(
        success: (tags) => tags[kind] ?? const [],
        orElse: () => const [],
      ),
    );
    final selected = context.select<PersonFormHolderCubit, Set<String>>(
      (cubit) => cubit.state.tagIds,
    );
    final form = context.read<PersonFormHolderCubit>();
    return TagChipGroup(
      title: title ?? TagKindLabels.title(kind),
      tags: tags,
      selectedIds: selected,
      onToggle: form.toggleTag,
      onAdd: (label) => form.addTag(kind, label),
      addLabel: TagKindLabels.add(kind),
      emptyHint: TagKindLabels.hint(kind),
    );
  }
}
