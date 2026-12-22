import 'package:auto_route/auto_route.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';
import 'package:orbit/application/backup/backup_status_watcher/backup_status_watcher_cubit.dart';
import 'package:orbit/di/locator.dart';
import 'package:orbit/presentation/backup/widgets/backup_labels.dart';
import 'package:orbit/presentation/core/router/app_router.gr.dart';
import 'package:orbit/presentation/settings/widgets/settings_row.dart';
import 'package:orbit_core/orbit_core.dart';

/// Opens Backup; says when the last one was.
class BackupRow extends StatelessWidget {
  const BackupRow({super.key});

  @override
  Widget build(BuildContext context) {
    final state = context.watch<BackupStatusWatcherCubit>().state;
    final clock = Locator.clock;
    return SettingsRow(
      icon: Icons.save_outlined,
      title: 'Backup',
      value: state.isLoaded
          ? BackupLabels.lastShort(
              state.lastExport,
              LocalMoment.now(clock).date,
              clock.currentUtcOffset(),
            )
          : null,
      onTap: () => context.router.push(const BackupRoute()),
    );
  }
}
