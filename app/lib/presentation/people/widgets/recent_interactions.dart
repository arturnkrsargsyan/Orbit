import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';
import 'package:orbit/application/interactions/person_interactions_watcher/person_interactions_watcher_cubit.dart';
import 'package:orbit/presentation/core/extensions/context_x.dart';
import 'package:orbit/presentation/people/widgets/interaction_tile.dart';
import 'package:orbit/presentation/people/widgets/person_section.dart';
import 'package:orbit_core/orbit_core.dart';

/// The latest few interactions with a person, newest first, and "See all"
/// for the full timeline.
class RecentInteractions extends StatelessWidget {
  const RecentInteractions({
    required this.person,
    required this.today,
    required this.onOpen,
    required this.onSeeAll,
    super.key,
  });

  final Person person;
  final LocalDate today;
  final ValueChanged<Interaction> onOpen;
  final VoidCallback onSeeAll;

  @override
  Widget build(BuildContext context) {
    final state = context.watch<PersonInteractionsWatcherCubit>().state;
    if (state.status != PersonInteractionsStatus.success) {
      return const SizedBox.shrink();
    }
    final recent = state.recent;

    return PersonSection(
      title: 'Recent interactions',
      children: [
        if (recent.isEmpty)
          Text(
            'Nothing logged with ${person.name} yet.',
            style: context.text.bodyMedium?.copyWith(
              color: context.colors.textSecondary,
            ),
          )
        else
          for (final interaction in recent)
            InteractionTile(
              interaction: interaction,
              others: [
                for (final id in interaction.participantIds)
                  if (id != person.id) ?state.people[id]?.name,
              ],
              today: today,
              onTap: () => onOpen(interaction),
            ),
        if (state.interactions.length > recent.length)
          Align(
            alignment: Alignment.centerLeft,
            child: TextButton(
              onPressed: onSeeAll,
              child: Text('See all (${state.interactions.length})'),
            ),
          ),
      ],
    );
  }
}
