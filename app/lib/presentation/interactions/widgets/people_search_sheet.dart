import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';
import 'package:orbit/application/interactions/interaction_form_holder/interaction_form_holder_cubit.dart';
import 'package:orbit/application/interactions/people_picker_watcher/people_picker_watcher_cubit.dart';
import 'package:orbit/presentation/core/theme/theme.dart';
import 'package:orbit/presentation/people/widgets/people_search_panel.dart';

/// Everyone, searchable, with several picks at once, for an interaction.
/// Typing a name nobody has offers to add them on the spot with just that
/// name (Stage 05 answers).
///
/// Uses the form's own cubits, so picks show on the form straight away.
Future<void> showPeopleSearchSheet(BuildContext context) =>
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      showDragHandle: true,
      builder: (_) => MultiBlocProvider(
        providers: [
          BlocProvider.value(value: context.read<PeoplePickerWatcherCubit>()),
          BlocProvider.value(value: context.read<InteractionFormHolderCubit>()),
        ],
        child: const _PeopleSearchSheet(),
      ),
    );

class _PeopleSearchSheet extends StatelessWidget {
  const _PeopleSearchSheet();

  @override
  Widget build(BuildContext context) {
    final picked = context.select<InteractionFormHolderCubit, Set<String>>(
      (cubit) => cubit.state.participantIds,
    );
    final form = context.read<InteractionFormHolderCubit>();
    return PeopleSearchPanel(
      pickedIds: picked,
      onTap: (person) => form.togglePerson(person.id),
      onAdd: form.addPerson,
      footer: Padding(
        padding: const EdgeInsets.all(OrbitSpacing.screen),
        child: SizedBox(
          width: double.infinity,
          child: FilledButton(
            onPressed: () => Navigator.of(context).pop(),
            child: Text(
              picked.isEmpty ? 'Done' : 'Done · ${picked.length} picked',
            ),
          ),
        ),
      ),
    );
  }
}
