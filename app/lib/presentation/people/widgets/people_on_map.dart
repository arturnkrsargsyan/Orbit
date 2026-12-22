import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';
import 'package:orbit/application/map/map_legend_holder/map_legend_holder_cubit.dart';
import 'package:orbit/application/map/map_watcher/map_watcher_cubit.dart';
import 'package:orbit/application/people/people_watcher/people_watcher_cubit.dart';
import 'package:orbit/presentation/core/theme/theme.dart';
import 'package:orbit/presentation/map/widgets/map_view.dart';
import 'package:orbit/presentation/people/widgets/people_header.dart';
import 'package:orbit/presentation/people/widgets/people_list_message.dart';
import 'package:orbit/presentation/people/widgets/people_view_switch.dart';
import 'package:orbit_core/orbit_core.dart';

/// People as a map (vault: D037, D054): the same people, search and filters
/// as the list; whoever they leave out fades instead of disappearing.
class PeopleOnMap extends StatelessWidget {
  const PeopleOnMap({
    required this.state,
    required this.onOpenFilters,
    required this.onAddPerson,
    required this.onViewChanged,
    this.headerWidth = double.infinity,
    super.key,
  });

  final PeopleWatcherState state;
  final VoidCallback onOpenFilters;
  final VoidCallback onAddPerson;
  final ValueChanged<PeopleView> onViewChanged;

  /// As wide as the list on wide windows, so the switch stays put under
  /// the mouse when you use it.
  final double headerWidth;

  /// Archived people are only on the list.
  void _showArchived(BuildContext context) {
    context.read<PeopleWatcherCubit>().setFilter(
      state.filter.copyWith(showArchived: true),
    );
    onViewChanged(PeopleView.list);
  }

  void _showEveryone(BuildContext context) => context.read<PeopleWatcherCubit>()
    ..setQuery('')
    // Archived isn't a filter you can see here, so it isn't cleared here.
    ..setFilter(PeopleFilter(showArchived: state.filter.showArchived));

  @override
  Widget build(BuildContext context) {
    final MapWatcherState(:status, :map, :layout) = context
        .watch<MapWatcherCubit>()
        .state;
    final header = Align(
      alignment: Alignment.topLeft,
      child: ConstrainedBox(
        constraints: BoxConstraints(maxWidth: headerWidth),
        child: PeopleHeader(view: PeopleView.map, onViewChanged: onViewChanged),
      ),
    );
    if (status == MapStatus.success && !map!.isEmpty) {
      return MapView(
        map: map,
        layout: layout!,
        header: header,
        query: state.query,
        onQueryChanged: context.read<PeopleWatcherCubit>().setQuery,
        matching: state.standingOut,
        activeFilters: state.filter.onMap.activeCount,
        onOpenFilters: onOpenFilters,
        onShowEveryone: () => _showEveryone(context),
        onAddPerson: onAddPerson,
        legendOpen: context.watch<MapLegendHolderCubit>().state,
        onLegendChanged: (open) =>
            unawaited(context.read<MapLegendHolderCubit>().setOpen(open: open)),
      );
    }
    return SafeArea(
      bottom: false,
      child: Column(
        children: [
          header,
          Expanded(
            child: switch (status) {
              MapStatus.inProgress => const SizedBox.shrink(),
              MapStatus.failure => const PeopleListMessage(
                icon: Icons.error_outline,
                title: 'Couldn’t load the map',
                message: 'Something went wrong while reading your data.',
              ),
              MapStatus.success => PeopleListMessage(
                icon: Icons.inventory_2_outlined,
                title: 'Everyone is archived',
                message: 'Archived people keep all their history.',
                actionLabel: 'Show archived',
                onAction: () => _showArchived(context),
              ),
            },
          ),
          const SizedBox(height: OrbitSpacing.lg),
        ],
      ),
    );
  }
}
