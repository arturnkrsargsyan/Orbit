import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';
import 'package:orbit/application/interactions/interaction_form_holder/interaction_form_holder_cubit.dart';
import 'package:orbit/application/interactions/people_picker_watcher/people_picker_watcher_cubit.dart';
import 'package:orbit/presentation/core/theme/theme.dart';
import 'package:orbit/presentation/core/ui/widgets/person_avatar.dart';
import 'package:orbit/presentation/interactions/widgets/people_search_sheet.dart';

/// "Who": the people you talk to most as one-tap chips, and "Search…" for
/// everyone else (or someone new). Several can be picked.
class ParticipantPicker extends StatelessWidget {
  const ParticipantPicker({super.key});

  /// Small enough to sit inside a chip next to the name.
  static const double _avatarSize = 24;

  @override
  Widget build(BuildContext context) {
    final picker = context.watch<PeoplePickerWatcherCubit>().state;
    final picked = context.select<InteractionFormHolderCubit, Set<String>>(
      (cubit) => cubit.state.participantIds,
    );
    final form = context.read<InteractionFormHolderCubit>();
    final chips = picker.chips(picked);

    return Wrap(
      spacing: OrbitSpacing.sm,
      runSpacing: OrbitSpacing.sm,
      children: [
        for (final person in chips)
          FilterChip(
            // The avatar stays when picked; the chip's fill shows the pick.
            showCheckmark: false,
            avatar: PersonAvatar(
              name: person.name,
              personId: person.id,
              size: _avatarSize,
            ),
            label: Text(person.name),
            selected: picked.contains(person.id),
            onSelected: (_) => form.togglePerson(person.id),
          ),
        ActionChip(
          avatar: Icon(
            picker.people.isEmpty ? Icons.person_add_outlined : Icons.search,
            size: 18,
          ),
          label: Text(picker.people.isEmpty ? 'Add person' : 'Search…'),
          onPressed: () => showPeopleSearchSheet(context),
        ),
      ],
    );
  }
}
