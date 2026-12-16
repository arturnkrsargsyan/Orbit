import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';
import 'package:orbit/application/backup/backup_import_performer/backup_import_performer_cubit.dart';
import 'package:orbit/di/locator.dart';
import 'package:orbit/presentation/backup/widgets/backup_busy.dart';
import 'package:orbit/presentation/backup/widgets/backup_labels.dart';
import 'package:orbit/presentation/backup/widgets/import_password_step.dart';
import 'package:orbit/presentation/backup/widgets/import_preview_step.dart';
import 'package:orbit/presentation/backup/widgets/import_result_step.dart';
import 'package:orbit/presentation/core/theme/theme.dart';
import 'package:orbit_core/orbit_core.dart';

/// Brings a backup in: picks the file first, then password if protected →
/// preview → merge → summary, all in this one sheet (vault: D038).
Future<void> showImportBackupSheet(BuildContext context) =>
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      useSafeArea: true,
      isScrollControlled: true,
      builder: (_) => BlocProvider(
        create: (_) => Locator.backupImportPerformerCubit..pick(),
        child: const _ImportBackupSheet(),
      ),
    );

class _ImportBackupSheet extends StatelessWidget {
  const _ImportBackupSheet();

  @override
  Widget build(BuildContext context) {
    final cubit = context.read<BackupImportPerformerCubit>();
    final clock = Locator.clock;
    void close() => Navigator.of(context).pop();
    return BlocConsumer<BackupImportPerformerCubit, BackupImportPerformerState>(
      listener: (context, state) {
        if (state.maybeWhen(cancelled: () => true, orElse: () => false)) {
          close();
        }
      },
      builder: (context, state) => SingleChildScrollView(
        padding: EdgeInsets.fromLTRB(
          OrbitSpacing.screen,
          0,
          OrbitSpacing.screen,
          OrbitSpacing.xl + MediaQuery.viewInsetsOf(context).bottom,
        ),
        child: AnimatedSize(
          duration: Durations.medium2,
          curve: Curves.easeOutCubic,
          alignment: Alignment.topCenter,
          child: state.when(
            initial: () => const BackupBusy('Opening…'),
            opening: () => const BackupBusy('Opening…'),
            cancelled: () => const SizedBox.shrink(),
            needsPassword: (wrongPassword, checking) => ImportPasswordStep(
              wrongPassword: wrongPassword,
              checking: checking,
              onUnlock: (password) => unawaited(cubit.unlock(password)),
            ),
            preview: (preview) => ImportPreviewStep(
              preview: preview,
              today: LocalMoment.now(clock).date,
              utcOffset: clock.currentUtcOffset(),
              onMerge: () => unawaited(cubit.merge()),
              onCancel: close,
            ),
            merging: () => const BackupBusy('Merging…'),
            merged: (summary) => ImportResultStep.merged(
              title: BackupLabels.merged(summary),
              lines: BackupLabels.summary(summary),
              onDone: close,
            ),
            failure: (problem) => ImportResultStep.problem(
              title: BackupLabels.problem(problem),
              onPickAnother: () => unawaited(cubit.pick()),
              onClose: close,
            ),
          ),
        ),
      ),
    );
  }
}
