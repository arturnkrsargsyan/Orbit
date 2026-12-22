import 'dart:async';

import 'package:auto_route/auto_route.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';
import 'package:orbit/application/backup/backup_status_watcher/backup_status_watcher_cubit.dart';
import 'package:orbit/di/locator.dart';
import 'package:orbit/presentation/backup/export_backup_sheet.dart';
import 'package:orbit/presentation/backup/import_backup_sheet.dart';
import 'package:orbit/presentation/backup/widgets/backup_labels.dart';
import 'package:orbit/presentation/settings/widgets/clear_all_tile.dart';
import 'package:orbit/presentation/settings/widgets/settings_card.dart';
import 'package:orbit/presentation/settings/widgets/settings_note.dart';
import 'package:orbit/presentation/settings/widgets/settings_page.dart';
import 'package:orbit_core/orbit_core.dart';

/// Settings → Backup: export (with when the last one was) and import, and
/// at the very bottom Clear all data (vault: D038, D056).
@RoutePage()
class BackupScreen extends StatelessWidget implements AutoRouteWrapper {
  const BackupScreen({super.key});

  @override
  Widget wrappedRoute(BuildContext context) => MultiBlocProvider(
    providers: [
      BlocProvider(create: (_) => Locator.backupStatusWatcherCubit..start()),
      // Clear all data warns that paired devices will bring it back. Not
      // lazy: nothing on the page shows them, so they'd be read too late.
      BlocProvider(
        lazy: false,
        create: (_) => Locator.syncPeersWatcherCubit..start(),
      ),
    ],
    child: this,
  );

  @override
  Widget build(BuildContext context) {
    final clock = Locator.clock;
    final status = context.watch<BackupStatusWatcherCubit>().state;
    return SettingsPage(
      title: 'Backup',
      children: [
        SettingsCard(
          children: [
            ListTile(
              leading: const Icon(Icons.upload_file_outlined),
              title: const Text('Export a backup'),
              subtitle: Text(
                status.isLoaded
                    ? BackupLabels.last(
                        status.lastExport,
                        LocalMoment.now(clock).date,
                        clock.currentUtcOffset(),
                      )
                    : 'Everything in one file, for safekeeping',
              ),
              onTap: () => unawaited(showExportBackupSheet(context)),
            ),
            ListTile(
              leading: const Icon(Icons.download_outlined),
              title: const Text('Import a backup'),
              subtitle: const Text('Merge a .orbit file into this app'),
              onTap: () => unawaited(showImportBackupSheet(context)),
            ),
            const SettingsNote(
              'A backup is one file with everything you logged: moods, '
              'people, interactions, connections, plans and tags. Settings '
              'aren’t in it.',
            ),
          ],
        ),
        const SettingsCard(children: [ClearAllTile()]),
      ],
    );
  }
}
