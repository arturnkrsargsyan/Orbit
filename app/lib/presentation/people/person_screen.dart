import 'package:auto_route/auto_route.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';
import 'package:orbit/application/people/person_performer/person_performer_cubit.dart';
import 'package:orbit/application/people/person_watcher/person_watcher_cubit.dart';
import 'package:orbit/di/locator.dart';
import 'package:orbit/presentation/core/router/app_router.gr.dart';
import 'package:orbit/presentation/interactions/open_interaction_form.dart';
import 'package:orbit/presentation/people/widgets/people_list_message.dart';
import 'package:orbit/presentation/people/widgets/person_details.dart';
import 'package:orbit_core/orbit_core.dart';

/// One person's full profile: how it's going (trend and effect on you),
/// recent interactions, connections, then what you know about them; and
/// "Log interaction" with them (vault: Person profile).
@RoutePage()
class PersonScreen extends StatelessWidget implements AutoRouteWrapper {
  const PersonScreen({
    @PathParam('personId') required this.personId,
    super.key,
  });

  final String personId;

  @override
  Widget wrappedRoute(BuildContext context) => MultiBlocProvider(
    providers: [
      BlocProvider(create: (_) => Locator.personWatcherCubit..start(personId)),
      BlocProvider(create: (_) => Locator.personPerformerCubit),
      BlocProvider(
        create: (_) => Locator.personInteractionsWatcherCubit..start(personId),
      ),
      BlocProvider(
        create: (_) => Locator.moodEffectWatcherCubit..start(personId),
      ),
      BlocProvider(
        create: (_) => Locator.personRelationsWatcherCubit..start(personId),
      ),
    ],
    child: this,
  );

  void _edit(BuildContext context, Person person) =>
      context.router.push(PersonFormRoute(person: person));

  void _showSnack(BuildContext context, String text, {SnackBarAction? action}) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(text), action: action));
  }

  /// Undo uses a cubit of its own: the snackbar can outlive this page (the
  /// user may go back first), and this page's cubits close with it.
  static Future<void> _undoArchive(String personId) async {
    final performer = Locator.personPerformerCubit;
    await performer.restore(personId);
    await performer.close();
  }

  @override
  Widget build(BuildContext context) {
    final person = context.select<PersonWatcherCubit, Person?>(
      (cubit) => cubit.state.maybeWhen(
        success: (person) => person,
        orElse: () => null,
      ),
    );
    final failed = context.select<PersonWatcherCubit, bool>(
      (cubit) =>
          cubit.state.maybeWhen(failure: () => true, orElse: () => false),
    );
    final performer = context.read<PersonPerformerCubit>();

    return BlocListener<PersonPerformerCubit, PersonPerformerState>(
      listener: (context, state) => state.whenOrNull<void>(
        archived: () => _showSnack(
          context,
          '${person?.name ?? 'Person'} archived',
          action: SnackBarAction(
            label: 'Undo',
            onPressed: () => _undoArchive(personId),
          ),
        ),
        restored: () =>
            _showSnack(context, '${person?.name ?? 'Person'} restored'),
        failure: (message) => _showSnack(context, message),
      ),
      child: Scaffold(
        floatingActionButton: person == null
            ? null
            : FloatingActionButton.extended(
                // No flight between pages: the tabs stay alive side by side, and
                // several buttons sharing the default hero tag would clash.
                heroTag: null,
                onPressed: () =>
                    openInteractionForm(context, personId: personId),
                icon: const Icon(Icons.forum_outlined),
                label: const Text('Log interaction'),
              ),
        appBar: AppBar(
          actions: [
            if (person != null) ...[
              IconButton(
                tooltip: 'Edit',
                icon: const Icon(Icons.edit_outlined),
                onPressed: () => _edit(context, person),
              ),
              PopupMenuButton<VoidCallback>(
                tooltip: 'More',
                onSelected: (action) => action(),
                itemBuilder: (_) => [
                  if (person.isArchived)
                    PopupMenuItem(
                      value: () => performer.restore(personId),
                      child: const ListTile(
                        leading: Icon(Icons.unarchive_outlined),
                        title: Text('Restore'),
                      ),
                    )
                  else
                    PopupMenuItem(
                      value: () => performer.archive(personId),
                      child: const ListTile(
                        leading: Icon(Icons.inventory_2_outlined),
                        title: Text('Archive'),
                        subtitle: Text('Hide from lists, keep history'),
                      ),
                    ),
                ],
              ),
            ],
          ],
        ),
        body: person != null
            ? PersonDetails(
                person: person,
                today: LocalMoment.now(Locator.clock).date,
                onEdit: () => _edit(context, person),
                onRestore: () => performer.restore(personId),
                onOpenInteraction: (interaction) =>
                    openInteractionForm(context, interaction: interaction),
                onSeeAll: () => context.router.push(
                  PersonTimelineRoute(personId: personId),
                ),
              )
            : failed
            ? const PeopleListMessage(
                icon: Icons.error_outline,
                title: 'Couldn’t load this person',
                message: 'Go back and try again.',
              )
            : const SizedBox.shrink(),
      ),
    );
  }
}
