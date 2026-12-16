import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';
import 'package:orbit/application/backup/backup_status_watcher/backup_status_watcher_cubit.dart';
import 'package:orbit/application/data/data_reset_performer/data_reset_performer_cubit.dart';
import 'package:orbit/application/sync/sync_peers_watcher/sync_peers_watcher_cubit.dart';
import 'package:orbit/di/locator.dart';
import 'package:orbit/presentation/backup/widgets/backup_labels.dart';
import 'package:orbit/presentation/settings/widgets/clear_all_dialog.dart';
import 'package:orbit/presentation/settings/widgets/settings_progress.dart';
import 'package:orbit_core/orbit_core.dart';

/// Deletes everything you logged, after a firm confirmation that says how
/// old the last backup is.
class ClearAllTile extends StatelessWidget {
  const ClearAllTile({super.key});

  Future<void> _clear(BuildContext context) async {
    final clock = Locator.clock;
    final backupLine = BackupLabels.last(
      context.read<BackupStatusWatcherCubit>().state.lastExport,
      LocalMoment.now(clock).date,
      clock.currentUtcOffset(),
    );
    final paired = context.read<SyncPeersWatcherCubit>().state.devices;
    final cubit = context.read<DataResetPerformerCubit>();
    if (await showClearAllDialog(
      context,
      backupLine: backupLine,
      hasPairedDevices: paired.isNotEmpty,
    )) {
      await cubit.clearAll();
    }
  }

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) => Locator.dataResetPerformerCubit,
      child: BlocConsumer<DataResetPerformerCubit, DataResetPerformerState>(
        listener: (context, state) {
          final message = state.whenOrNull(
            cleared: () => 'All data cleared',
            failure: () => 'Couldn’t clear. Please try again.',
          );
          if (message == null) return;
          ScaffoldMessenger.of(context)
            ..hideCurrentSnackBar()
            ..showSnackBar(SnackBar(content: Text(message)));
        },
        builder: (context, state) {
          final isBusy = state.maybeWhen(
            inProgress: () => true,
            orElse: () => false,
          );
          final error = Theme.of(context).colorScheme.error;
          return ListTile(
            leading: Icon(Icons.delete_forever_outlined, color: error),
            title: Text('Clear all data', style: TextStyle(color: error)),
            subtitle: const Text('Deletes everything you logged'),
            trailing: isBusy ? const SettingsProgress() : null,
            onTap: isBusy ? null : () => unawaited(_clear(context)),
          );
        },
      ),
    );
  }
}
