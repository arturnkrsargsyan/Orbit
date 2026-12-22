import 'dart:async';

import 'package:auto_route/auto_route.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';
import 'package:orbit/application/people/people_watcher/people_watcher_cubit.dart';
import 'package:orbit/di/locator.dart';
import 'package:orbit/presentation/core/router/app_router.gr.dart';
import 'package:orbit/presentation/core/ui/widgets/empty_state.dart';
import 'package:orbit/presentation/core/ui/widgets/orbit_page_header.dart';
import 'package:orbit/presentation/people/widgets/kept_view.dart';
import 'package:orbit/presentation/people/widgets/people_filter_sheet.dart';
import 'package:orbit/presentation/people/widgets/people_list.dart';
import 'package:orbit/presentation/people/widgets/people_list_detail.dart';
import 'package:orbit/presentation/people/widgets/people_list_message.dart';
import 'package:orbit/presentation/people/widgets/people_on_map.dart';
import 'package:orbit/presentation/people/widgets/people_view_switch.dart';

/// Everyone you track, as a map or a list with one search and one set of
/// filters, and the way in to each person (vault: D054).
@RoutePage()
class PeopleScreen extends StatefulWidget implements AutoRouteWrapper {
  const PeopleScreen({super.key});

  @override
  Widget wrappedRoute(BuildContext context) => MultiBlocProvider(
    providers: [
      BlocProvider(create: (_) => Locator.peopleWatcherCubit..start()),
      BlocProvider(create: (_) => Locator.mapWatcherCubit..start()),
      BlocProvider(create: (_) => Locator.mapLegendHolderCubit..load()),
    ],
    child: this,
  );

  @override
  State<PeopleScreen> createState() => _PeopleScreenState();
}

/// Stateful for the view: the last choice holds until Orbit closes, as the
/// tabs stay alive that long.
class _PeopleScreenState extends State<PeopleScreen> {
  PeopleView _view = PeopleView.map;

  void _setView(PeopleView view) => setState(() => _view = view);

  void _addPerson() => unawaited(context.router.push(PersonFormRoute()));

  Future<void> _openFilters() async {
    final cubit = context.read<PeopleWatcherCubit>();
    final PeopleWatcherState(:filter, :usedTags) = cubit.state;
    final onMap = _view == PeopleView.map;
    final chosen = await showPeopleFilterSheet(
      context,
      filter: onMap ? filter.onMap : filter,
      tags: usedTags,
      countFor: (draft) => cubit.state.copyWith(filter: draft).visible.length,
      onMap: onMap,
    );
    if (chosen == null) return;
    cubit.setFilter(
      // The map's sheet doesn't ask about archived people: keep the
      // list's answer.
      onMap ? chosen.copyWith(showArchived: filter.showArchived) : chosen,
    );
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<PeopleWatcherCubit>().state;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return switch (state.status) {
      PeopleStatus.inProgress => const Scaffold(
        appBar: OrbitPageHeader(title: 'People'),
      ),
      PeopleStatus.failure => Scaffold(
        appBar: const OrbitPageHeader(title: 'People'),
        body: PeopleListMessage(
          icon: Icons.error_outline,
          title: 'Couldn’t load people',
          message: 'Something went wrong while reading your data.',
          actionLabel: 'Try again',
          onAction: context.read<PeopleWatcherCubit>().retry,
        ),
      ),
      PeopleStatus.success when !state.hasAnyone => Scaffold(
        appBar: const OrbitPageHeader(title: 'People'),
        body: EmptyState(
          icon: Icons.people_outline,
          title: 'No one here yet',
          message:
              'Add the people who matter to you: their character and '
              'your history together.',
          action: FilledButton.icon(
            onPressed: _addPerson,
            icon: const Icon(Icons.person_add_alt_1_outlined),
            label: const Text('Add person'),
          ),
        ),
      ),
      PeopleStatus.success => AnnotatedRegion<SystemUiOverlayStyle>(
        // No app bar here to set the status bar icons, so say it directly.
        value: isDark ? SystemUiOverlayStyle.light : SystemUiOverlayStyle.dark,
        child: LayoutBuilder(
          builder: (context, constraints) {
            final split = PeopleListDetail.fits(constraints.maxWidth);
            final showsMap = _view == PeopleView.map;
            // Both stay alive, so each keeps its place: where you were on
            // the map, how far down the list, who's open beside it.
            return Stack(
              fit: StackFit.expand,
              children: [
                KeptView(
                  isShown: showsMap,
                  child: Scaffold(
                    // The keyboard belongs to the search sheet above.
                    resizeToAvoidBottomInset: false,
                    body: PeopleOnMap(
                      state: state,
                      onOpenFilters: _openFilters,
                      onAddPerson: _addPerson,
                      onViewChanged: _setView,
                      headerWidth: split
                          ? PeopleListDetail.listWidth
                          : double.infinity,
                    ),
                  ),
                ),
                KeptView(
                  isShown: !showsMap,
                  child: split
                      ? PeopleListDetail(
                          state: state,
                          onOpenFilters: _openFilters,
                          onAddPerson: _addPerson,
                          onViewChanged: _setView,
                        )
                      : Scaffold(
                          floatingActionButton: FloatingActionButton.extended(
                            // No flight between pages: the tabs stay alive
                            // side by side, and several buttons sharing the
                            // default hero tag would clash.
                            heroTag: null,
                            onPressed: _addPerson,
                            icon: const Icon(Icons.person_add_alt_1_outlined),
                            label: const Text('Add person'),
                          ),
                          body: PeopleList(
                            state: state,
                            onOpenFilters: _openFilters,
                            onOpenPerson: (person) => unawaited(
                              context.router.push(
                                PersonRoute(personId: person.id),
                              ),
                            ),
                            onViewChanged: _setView,
                          ),
                        ),
                ),
              ],
            );
          },
        ),
      ),
    };
  }
}
