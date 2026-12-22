import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';
import 'package:orbit/application/interactions/people_picker_watcher/people_picker_watcher_cubit.dart';
import 'package:orbit/application/people/relation_form_holder/relation_form_holder_cubit.dart';
import 'package:orbit/application/people/relation_performer/relation_performer_cubit.dart';
import 'package:orbit/application/tags/tags_watcher/tags_watcher_cubit.dart';
import 'package:orbit/di/locator.dart';
import 'package:orbit/presentation/core/extensions/context_x.dart';
import 'package:orbit/presentation/core/theme/theme.dart';
import 'package:orbit/presentation/core/ui/utils/soft_counter.dart';
import 'package:orbit/presentation/core/ui/widgets/orbit_sheet.dart';
import 'package:orbit/presentation/people/utils/relation_labels.dart';
import 'package:orbit/presentation/people/widgets/people_search_panel.dart';
import 'package:orbit_core/orbit_core.dart';

/// Adds or edits a connection on [person]'s profile by writing its
/// sentence: "[Ani] is [Ben]’s [sister]", with a swap for one-way labels
/// like boss or teacher (vault: D005 Relations as sentences).
Future<void> showRelationSheet(
  BuildContext context, {
  required Person person,
  Relation? relation,
}) => OrbitSheet.show<void>(
  context: context,
  builder: (_) => MultiBlocProvider(
    providers: [
      BlocProvider(
        create: (_) {
          final form = Locator.relationFormHolderCubit;
          relation == null
              ? form.startNew(person.id)
              : form.startEdit(relation, personId: person.id);
          return form;
        },
      ),
      BlocProvider(create: (_) => Locator.relationPerformerCubit),
      BlocProvider(
        lazy: false,
        create: (_) => Locator.peoplePickerWatcherCubit..start(),
      ),
      BlocProvider(
        lazy: false,
        create: (_) =>
            Locator.tagsWatcherCubit..start(const {TagKind.relation}),
      ),
    ],
    child: const _RelationSheet(),
  ),
);

/// Stateful for the label and note controllers, which keep the cursor where
/// it is while the cubit holds the values.
class _RelationSheet extends StatefulWidget {
  const _RelationSheet();

  @override
  State<_RelationSheet> createState() => _RelationSheetState();
}

class _RelationSheetState extends State<_RelationSheet> {
  late final RelationFormHolderCubit _form = context.read();
  late final _label = TextEditingController(text: _form.state.label);
  late final _note = TextEditingController(text: _form.state.note);

  /// Suggestions under the label field: enough to spot a match, few
  /// enough to stay one or two rows.
  static const int _suggestionCount = 8;

  @override
  void dispose() {
    _label.dispose();
    _note.dispose();
    super.dispose();
  }

  void _useLabel(String label) {
    _label.text = label;
    _form.setLabel(label);
  }

  Future<void> _pickOther() => OrbitSheet.show<void>(
    context: context,
    builder: (sheetContext) => MultiBlocProvider(
      providers: [
        BlocProvider.value(value: context.read<PeoplePickerWatcherCubit>()),
        BlocProvider.value(value: _form),
      ],
      child: PeopleSearchPanel(
        multiple: false,
        pickedIds: {?_form.state.otherId},
        hiddenIds: {_form.state.personId},
        onTap: (person) {
          _form.pickOther(person.id);
          Navigator.of(sheetContext).pop();
        },
        onAdd: (name) async {
          final ok = await _form.addPerson(name);
          if (ok && sheetContext.mounted) Navigator.of(sheetContext).pop();
          return ok;
        },
      ),
    ),
  );

  @override
  Widget build(BuildContext context) {
    final form = context.watch<RelationFormHolderCubit>().state;
    final people = context.select<PeoplePickerWatcherCubit, List<Person>>(
      (cubit) => cubit.state.people,
    );
    final performer = context.watch<RelationPerformerCubit>().state;
    final isBusy = performer.maybeWhen(
      inProgress: () => true,
      orElse: () => false,
    );
    final error = performer.whenOrNull(failure: (message) => message);
    String? nameOf(String? id) =>
        people.where((p) => p.id == id).firstOrNull?.name;
    final personName = nameOf(form.personId) ?? '';
    final otherName = nameOf(form.otherId);
    final labels = context.select<TagsWatcherCubit, List<Tag>>(
      (cubit) => cubit.state.maybeWhen(
        success: (tags) => tags[TagKind.relation] ?? const [],
        orElse: () => const [],
      ),
    );
    final typed = TagLabel.normalise(form.label);
    final typedKey = TagLabel.matchKey(typed);
    // The preview reads both ways once the label typed is one that does.
    final typedMutual = labels.any(
      (tag) => tag.mutual && TagLabel.matchKey(tag.label) == typedKey,
    );
    final suggestions = [
      for (final tag in labels)
        if (tag.label != typed && tag.label.contains(typed)) tag.label,
    ].take(_suggestionCount);
    final keyboard = MediaQuery.viewInsetsOf(context).bottom;

    final personChip = Chip(label: Text(personName));
    final otherChip = ActionChip(
      avatar: const Icon(Icons.person_search_outlined, size: 18),
      label: Text(otherName ?? 'Pick someone'),
      tooltip: 'Pick the other person',
      onPressed: _pickOther,
    );
    final first = form.personIsSubject ? personChip : otherChip;
    final second = form.personIsSubject ? otherChip : personChip;

    return BlocListener<RelationPerformerCubit, RelationPerformerState>(
      listener: (context, state) =>
          state.whenOrNull<void>(saved: (_) => Navigator.of(context).pop()),
      child: Padding(
        padding: EdgeInsets.fromLTRB(
          OrbitSpacing.screen,
          0,
          OrbitSpacing.screen,
          OrbitSpacing.screen + keyboard,
        ),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                form.isEditing ? 'Edit connection' : 'New connection',
                style: context.text.titleLarge,
              ),
              const SizedBox(height: OrbitSpacing.lg),
              // The sentence itself, with the people as its blanks.
              Wrap(
                crossAxisAlignment: WrapCrossAlignment.center,
                spacing: OrbitSpacing.sm,
                runSpacing: OrbitSpacing.sm,
                children: [
                  first,
                  Text('is', style: context.text.bodyLarge),
                  second,
                  Text('’s', style: context.text.bodyLarge),
                  IconButton(
                    tooltip: 'Swap',
                    icon: const Icon(Icons.swap_horiz),
                    onPressed: _form.swap,
                  ),
                ],
              ),
              const SizedBox(height: OrbitSpacing.md),
              TextField(
                controller: _label,
                textCapitalization: TextCapitalization.none,
                onChanged: _form.setLabel,
                decoration: const InputDecoration(
                  labelText: 'What they are',
                  hintText: 'sister, boss, teacher…',
                ),
              ),
              if (suggestions.isNotEmpty) ...[
                const SizedBox(height: OrbitSpacing.sm),
                Wrap(
                  spacing: OrbitSpacing.xs,
                  runSpacing: OrbitSpacing.xs,
                  children: [
                    for (final label in suggestions)
                      ActionChip(
                        label: Text(label),
                        onPressed: () => _useLabel(label),
                      ),
                  ],
                ),
              ],
              const SizedBox(height: OrbitSpacing.md),
              TextField(
                controller: _note,
                maxLength: RelationFormHolderCubit.noteMaxLength,
                buildCounter: softCounter,
                textCapitalization: TextCapitalization.sentences,
                onChanged: _form.setNote,
                decoration: const InputDecoration(labelText: 'Note (optional)'),
              ),
              if (otherName != null && typed.isNotEmpty) ...[
                const SizedBox(height: OrbitSpacing.sm),
                Text(
                  form.personIsSubject
                      ? RelationLabels.sentence(
                          personName,
                          otherName,
                          typed,
                          mutual: typedMutual,
                        )
                      : RelationLabels.sentence(
                          otherName,
                          personName,
                          typed,
                          mutual: typedMutual,
                        ),
                  style: context.text.bodyMedium?.copyWith(
                    color: context.colors.textSecondary,
                  ),
                ),
              ],
              if (error != null) ...[
                const SizedBox(height: OrbitSpacing.sm),
                Text(
                  error,
                  style: context.text.bodyMedium?.copyWith(
                    color: Theme.of(context).colorScheme.error,
                  ),
                ),
              ],
              const SizedBox(height: OrbitSpacing.lg),
              SizedBox(
                width: double.infinity,
                child: FilledButton(
                  onPressed: form.canSave && !isBusy
                      ? () => context.read<RelationPerformerCubit>().save(
                          _form.state,
                        )
                      : null,
                  child: const Text('Save connection'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
