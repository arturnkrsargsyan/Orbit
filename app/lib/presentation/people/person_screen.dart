import 'package:auto_route/auto_route.dart';
import 'package:flutter/rendering.dart';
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
class PersonScreen extends StatefulWidget implements AutoRouteWrapper {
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
        create: (_) => Locator.personInsightsWatcherCubit..start(personId),
      ),
      BlocProvider(
        create: (_) => Locator.personRelationsWatcherCubit..start(personId),
      ),
      BlocProvider(
        create: (_) => Locator.personPlansWatcherCubit..start(personId),
      ),
    ],
    child: this,
  );

  @override
  State<PersonScreen> createState() => _PersonScreenState();
}

/// Stateful for one thing: whether the header's name has scrolled out of
/// sight, so the app bar can show it instead.
class _PersonScreenState extends State<PersonScreen> {
  final _nameKey = GlobalKey();
  final _nameHidden = ValueNotifier(false);

  String get personId => widget.personId;

  @override
  void dispose() {
    _nameHidden.dispose();
    super.dispose();
  }

  /// Set while a measurement waits for the end of the frame, so a burst
  /// of scroll notifications measures once.
  bool _measureScheduled = false;

  /// Notifications arrive before the list lays out the new position (and
  /// while it may be dropping the header), so measuring waits for the frame
  /// to finish.
  bool _onScroll(ScrollNotification notification) {
    if (notification.depth != 0 || _measureScheduled) return false;
    _measureScheduled = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _measureScheduled = false;
      if (mounted) _measureName();
    });
    return false;
  }

  /// The name counts as hidden once its bottom edge has passed under the
  /// app bar. Measured rather than guessed: the archived banner and text
  /// size move it. Far down the list the header isn't built at all; then
  /// the last answer (hidden) stands.
  void _measureName() {
    final context = _nameKey.currentContext;
    final box = context?.findRenderObject();
    if (context == null || box is! RenderBox || !box.hasSize) return;
    final position = Scrollable.maybeOf(context)?.position;
    if (position == null) return;
    final top = RenderAbstractViewport.of(box).getOffsetToReveal(box, 0).offset;
    _nameHidden.value = position.pixels > top + box.size.height;
  }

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

  /// Quick, so the title keeps up with the scroll.
  static const Duration _titleFade = Duration(milliseconds: 150);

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
          title: ValueListenableBuilder(
            valueListenable: _nameHidden,
            builder: (_, hidden, _) => AnimatedSwitcher(
              duration: _titleFade,
              child: hidden && person != null
                  ? Text(person.name, key: const ValueKey('name'))
                  : const SizedBox.shrink(),
            ),
          ),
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
            ? NotificationListener<ScrollNotification>(
                onNotification: _onScroll,
                child: PersonDetails(
                  nameKey: _nameKey,
                  person: person,
                  today: LocalMoment.now(Locator.clock).date,
                  onEdit: () => _edit(context, person),
                  onRestore: () => performer.restore(personId),
                  onOpenInteraction: (interaction) =>
                      openInteractionForm(context, interaction: interaction),
                  onSeeAll: () => context.router.push(
                    PersonTimelineRoute(personId: personId),
                  ),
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
