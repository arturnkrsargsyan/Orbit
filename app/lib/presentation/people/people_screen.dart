import 'package:auto_route/auto_route.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';
import 'package:orbit/application/people/people_watcher/people_watcher_cubit.dart';
import 'package:orbit/application/tags/tags_watcher/tags_watcher_cubit.dart';
import 'package:orbit/di/locator.dart';
import 'package:orbit/presentation/core/router/app_router.gr.dart';
import 'package:orbit/presentation/core/ui/widgets/empty_state.dart';
import 'package:orbit/presentation/core/ui/widgets/orbit_page_header.dart';
import 'package:orbit/presentation/people/widgets/people_filter_sheet.dart';
import 'package:orbit/presentation/people/widgets/people_list.dart';
import 'package:orbit/presentation/people/widgets/people_list_detail.dart';
import 'package:orbit/presentation/people/widgets/people_list_message.dart';
import 'package:orbit_core/orbit_core.dart';

/// Everyone you track: search, sort, filter, and the way in to each person.
@RoutePage()
class PeopleScreen extends StatelessWidget implements AutoRouteWrapper {
  const PeopleScreen({super.key});

  @override
  Widget wrappedRoute(BuildContext context) => MultiBlocProvider(
    providers: [
      BlocProvider(create: (_) => Locator.peopleWatcherCubit..start()),
      // For the filter sheet's tag chips. Not lazy: the tags should be
      // loaded by the time the sheet opens, not start loading then.
      BlocProvider(
        lazy: false,
        create: (_) =>
            Locator.tagsWatcherCubit..start(PersonInput.allowedTagKinds),
      ),
    ],
    child: this,
  );

  void _openPerson(BuildContext context, Person person) =>
      context.router.push(PersonRoute(personId: person.id));

  void _addPerson(BuildContext context) =>
      context.router.push(PersonFormRoute());

  Future<void> _openFilters(
    BuildContext context,
    PeopleWatcherState state,
  ) async {
    final cubit = context.read<PeopleWatcherCubit>();
    final tags = context.read<TagsWatcherCubit>().state.maybeWhen(
      success: (tags) => tags,
      orElse: () => const <TagKind, List<Tag>>{},
    );
    final filter = await showPeopleFilterSheet(
      context,
      filter: state.filter,
      tags: tags,
      countFor: (draft) => cubit.state.copyWith(filter: draft).visible.length,
    );
    if (filter != null) cubit.setFilter(filter);
  }

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<PeopleWatcherCubit, PeopleWatcherState>(
      builder: (context, state) => LayoutBuilder(
        builder: (context, constraints) {
          final showList =
              state.status == PeopleStatus.success && state.hasAnyone;
          final split = showList && PeopleListDetail.fits(constraints.maxWidth);
          return Scaffold(
            // With people, the list draws its own header, which scrolls
            // away (see PeopleList).
            appBar: showList ? null : const OrbitPageHeader(title: 'People'),
            // Side by side, the list has its own button (PeopleListDetail).
            floatingActionButton: showList && !split
                ? FloatingActionButton.extended(
                    // No flight between pages: the tabs stay alive side by side, and
                    // several buttons sharing the default hero tag would clash.
                    heroTag: null,
                    onPressed: () => _addPerson(context),
                    icon: const Icon(Icons.person_add_alt_1_outlined),
                    label: const Text('Add person'),
                  )
                : null,
            body: switch (state.status) {
              PeopleStatus.inProgress => const SizedBox.shrink(),
              PeopleStatus.failure => PeopleListMessage(
                icon: Icons.error_outline,
                title: 'Couldn’t load people',
                message: 'Something went wrong while reading your data.',
                actionLabel: 'Try again',
                onAction: context.read<PeopleWatcherCubit>().retry,
              ),
              PeopleStatus.success when !state.hasAnyone => EmptyState(
                icon: Icons.people_outline,
                title: 'No one here yet',
                message:
                    'Add the people who matter to you: their character, your '
                    'history together, and how often you’d like to talk.',
                action: FilledButton.icon(
                  onPressed: () => _addPerson(context),
                  icon: const Icon(Icons.person_add_alt_1_outlined),
                  label: const Text('Add person'),
                ),
              ),
              PeopleStatus.success when split => PeopleListDetail(
                state: state,
                onOpenFilters: () => _openFilters(context, state),
                onAddPerson: () => _addPerson(context),
              ),
              PeopleStatus.success => PeopleList(
                state: state,
                onOpenFilters: () => _openFilters(context, state),
                onOpenPerson: (person) => _openPerson(context, person),
              ),
            },
          );
        },
      ),
    );
  }
}
