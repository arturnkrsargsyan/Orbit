import 'package:auto_route/auto_route.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';
import 'package:orbit/application/sync/sync_peers_watcher/sync_peers_watcher_cubit.dart';
import 'package:orbit/presentation/core/router/app_router.gr.dart';
import 'package:orbit/presentation/settings/widgets/settings_row.dart';
import 'package:orbit/presentation/sync/widgets/sync_labels.dart';

/// Opens Sync; says which device this one is paired with.
class SyncRow extends StatelessWidget {
  const SyncRow({super.key});

  @override
  Widget build(BuildContext context) {
    final state = context.watch<SyncPeersWatcherCubit>().state;
    return SettingsRow(
      icon: Icons.sync,
      title: 'Sync',
      value: state.isLoaded ? SyncLabels.pairedWith(state.devices) : null,
      onTap: () => context.router.push(const SyncRoute()),
    );
  }
}
