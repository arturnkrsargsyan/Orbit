import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';
import 'package:orbit/application/interactions/people_picker_watcher/people_picker_watcher_cubit.dart';
import 'package:orbit/application/plans/plan_form_holder/plan_form_holder_cubit.dart';
import 'package:orbit/presentation/core/theme/theme.dart';
import 'package:orbit/presentation/core/ui/widgets/orbit_sheet.dart';
import 'package:orbit/presentation/core/ui/widgets/person_avatar.dart';
import 'package:orbit/presentation/people/widgets/people_search_panel.dart';
import 'package:orbit_core/orbit_core.dart';

/// "With": the picked people as chips (tap to remove), and "Add someone"
/// to search everyone or add someone new on the spot.
class PlanPeoplePicker extends StatelessWidget {
  const PlanPeoplePicker({super.key});

  /// Small enough to sit inside a chip next to the name.
  static const double _avatarSize = 24;

  Future<void> _search(BuildContext context) {
    final form = context.read<PlanFormHolderCubit>();
    return OrbitSheet.show<void>(
      context: context,
      builder: (sheetContext) => MultiBlocProvider(
        providers: [
          BlocProvider.value(value: context.read<PeoplePickerWatcherCubit>()),
          BlocProvider.value(value: form),
        ],
        child: BlocBuilder<PlanFormHolderCubit, PlanFormHolderState>(
          builder: (context, state) => PeopleSearchPanel(
            pickedIds: state.personIds,
            onTap: (person) => form.togglePerson(person.id),
            onAdd: form.addPerson,
            footer: Padding(
              padding: const EdgeInsets.all(OrbitSpacing.screen),
              child: SizedBox(
                width: double.infinity,
                child: FilledButton(
                  onPressed: () => Navigator.of(sheetContext).pop(),
                  child: Text(
                    state.personIds.isEmpty
                        ? 'Done'
                        : 'Done · ${state.personIds.length} picked',
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final picked = context.select<PlanFormHolderCubit, Set<String>>(
      (cubit) => cubit.state.personIds,
    );
    final people = context.select<PeoplePickerWatcherCubit, List<Person>>(
      (cubit) => cubit.state.people,
    );
    final form = context.read<PlanFormHolderCubit>();

    return Wrap(
      spacing: OrbitSpacing.sm,
      runSpacing: OrbitSpacing.sm,
      children: [
        for (final person in people)
          if (picked.contains(person.id))
            InputChip(
              avatar: PersonAvatar(
                name: person.name,
                personId: person.id,
                size: _avatarSize,
              ),
              label: Text(person.name),
              deleteButtonTooltipMessage: 'Remove ${person.name}',
              onDeleted: () => form.togglePerson(person.id),
            ),
        ActionChip(
          avatar: const Icon(Icons.person_add_outlined, size: 18),
          label: Text(picked.isEmpty ? 'Pick someone' : 'Add someone'),
          onPressed: () => _search(context),
        ),
      ],
    );
  }
}
