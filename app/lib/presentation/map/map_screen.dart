import 'package:auto_route/auto_route.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';
import 'package:orbit/application/map/map_watcher/map_watcher_cubit.dart';
import 'package:orbit/di/locator.dart';
import 'package:orbit/presentation/core/ui/widgets/empty_state.dart';
import 'package:orbit/presentation/core/ui/widgets/orbit_page_header.dart';
import 'package:orbit/presentation/map/widgets/map_view.dart';

/// Everyone around you on one map you travel across (vault: D037 People
/// map as a sky).
@RoutePage()
class MapScreen extends StatelessWidget implements AutoRouteWrapper {
  const MapScreen({super.key});

  @override
  Widget wrappedRoute(BuildContext context) => BlocProvider(
    create: (_) => Locator.mapWatcherCubit..start(),
    child: this,
  );

  @override
  Widget build(BuildContext context) {
    final state = context.watch<MapWatcherCubit>().state;
    final map = state.map;
    final layout = state.layout;
    const header = OrbitPageHeader(title: 'Map');
    final hasMap =
        state.status == MapStatus.success &&
        map != null &&
        layout != null &&
        !map.isEmpty;
    return Scaffold(
      // The map runs under its own see-through header instead.
      appBar: hasMap ? null : header,
      body: switch (state.status) {
        MapStatus.inProgress => const SizedBox.shrink(),
        MapStatus.failure => const EmptyState(
          icon: Icons.error_outline,
          title: 'Couldn’t load the map',
          message: 'Something went wrong while reading your data.',
        ),
        MapStatus.success when map == null || layout == null || map.isEmpty =>
          const EmptyState(
            icon: Icons.bubble_chart_outlined,
            title: 'Your orbit is empty',
            message:
                'Add people and how they know each other to see the map of '
                'everyone around you.',
          ),
        MapStatus.success => MapView(
          map: map!,
          layout: layout!,
          header: const OrbitPageHeader(
            title: 'Map',
            backgroundColor: Colors.transparent,
          ),
        ),
      },
    );
  }
}
