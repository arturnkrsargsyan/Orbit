import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';
import 'package:orbit/application/backup/backup_status_watcher/backup_status_watcher_cubit.dart';
import 'package:orbit/di/locator.dart';
import 'package:orbit/presentation/backup/export_backup_sheet.dart';
import 'package:orbit/presentation/backup/import_backup_sheet.dart';
import 'package:orbit/presentation/backup/widgets/backup_labels.dart';
import 'package:orbit_core/orbit_core.dart';

/// Export (with when the last backup was) and import (vault: D038).
class BackupTiles extends StatelessWidget {
  const BackupTiles({super.key});

  @override
  Widget build(BuildContext context) {
    final clock = Locator.clock;
    return Column(
      children: [
        BlocBuilder<BackupStatusWatcherCubit, BackupStatusWatcherState>(
          builder: (context, state) => ListTile(
            leading: const Icon(Icons.upload_file_outlined),
            title: const Text('Export a backup'),
            subtitle: Text(
              state.isLoaded
                  ? BackupLabels.last(
                      state.lastExport,
                      LocalMoment.now(clock).date,
                      clock.currentUtcOffset(),
                    )
                  : 'Everything in one file, for safekeeping',
            ),
            onTap: () => unawaited(showExportBackupSheet(context)),
          ),
        ),
        ListTile(
          leading: const Icon(Icons.download_outlined),
          title: const Text('Import a backup'),
          subtitle: const Text('Merge a .orbit file into this app'),
          onTap: () => unawaited(showImportBackupSheet(context)),
        ),
      ],
    );
  }
}
