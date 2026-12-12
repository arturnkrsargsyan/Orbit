import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';
import 'package:orbit/application/people/people_watcher/people_watcher_cubit.dart';
import 'package:orbit/presentation/core/theme/theme.dart';
import 'package:orbit/presentation/people/widgets/active_filter_chips.dart';
import 'package:orbit/presentation/people/widgets/people_list_message.dart';
import 'package:orbit/presentation/people/widgets/people_toolbar.dart';
import 'package:orbit/presentation/people/widgets/person_row.dart';
import 'package:orbit_core/orbit_core.dart';

/// The People tab once someone exists: search, sort and filter on top, the
/// active filters as chips, then the people (or why nobody shows).
class PeopleList extends StatelessWidget {
  const PeopleList({
    super.key,
    required this.state,
    required this.onOpenFilters,
    required this.onOpenPerson,
  });

  final PeopleWatcherState state;
  final VoidCallback onOpenFilters;
  final ValueChanged<Person> onOpenPerson;

  /// Space under the last row, so the "Add person" button never covers it.
  static const double _fabClearance = 88;

  @override
  Widget build(BuildContext context) {
    final cubit = context.read<PeopleWatcherCubit>();
    final people = state.visible;
    final filter = state.filter;

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(
            OrbitSpacing.screen,
            OrbitSpacing.xs,
            OrbitSpacing.sm,
            OrbitSpacing.sm,
          ),
          child: PeopleToolbar(
            query: state.query,
            sort: state.sort,
            activeFilters: filter.activeCount,
            onQueryChanged: cubit.setQuery,
            onSortChanged: cubit.setSort,
            onOpenFilters: onOpenFilters,
          ),
        ),
        if (!filter.isEmpty)
          Padding(
            padding: const EdgeInsets.fromLTRB(
              OrbitSpacing.screen,
              0,
              OrbitSpacing.screen,
              OrbitSpacing.sm,
            ),
            child: Align(
              alignment: Alignment.centerLeft,
              child: ActiveFilterChips(
                filter: filter,
                onChanged: cubit.setFilter,
              ),
            ),
          ),
        Expanded(
          child: people.isEmpty
              ? _noMatch(cubit)
              : ListView.builder(
                  padding: const EdgeInsets.fromLTRB(
                    OrbitSpacing.sm,
                    0,
                    OrbitSpacing.sm,
                    _fabClearance,
                  ),
                  itemCount: people.length,
                  itemBuilder: (context, index) {
                    final person = people[index];
                    return PersonRow(
                      key: ValueKey(person.id),
                      person: person,
                      lastContact: state.lastContacts[person.id],
                      today: state.today,
                      onTap: () => onOpenPerson(person),
                    );
                  },
                ),
        ),
      ],
    );
  }

  /// Nobody to show although people exist: say why and offer the way back.
  Widget _noMatch(PeopleWatcherCubit cubit) {
    if (state.filter.isEmpty && state.query.trim().isEmpty) {
      return PeopleListMessage(
        icon: Icons.inventory_2_outlined,
        title: 'Everyone is archived',
        message: 'Archived people keep all their history.',
        actionLabel: 'Show archived',
        onAction: () =>
            cubit.setFilter(state.filter.copyWith(showArchived: true)),
      );
    }
    return PeopleListMessage(
      icon: Icons.search_off,
      title: 'No one matches',
      message: state.filter.isEmpty
          ? 'Try another name.'
          : 'Try another name or fewer filters.',
      actionLabel: state.filter.isEmpty ? null : 'Clear filters',
      onAction: state.filter.isEmpty ? null : cubit.clearFilters,
    );
  }
}
