import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';
import 'package:orbit/application/backup/backup_status_watcher/backup_status_watcher_cubit.dart';
import 'package:orbit/di/locator.dart';
import 'package:orbit/presentation/backup/export_backup_sheet.dart';
import 'package:orbit/presentation/core/extensions/context_x.dart';
import 'package:orbit/presentation/core/theme/theme.dart';
import 'package:orbit/presentation/core/utils/date_labels.dart';
import 'package:orbit_core/orbit_core.dart';

/// A gentle nudge to back up after 30 days without one (vault: D038).
/// Takes no room when not due.
class BackupReminderCard extends StatelessWidget {
  const BackupReminderCard({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<BackupStatusWatcherCubit, BackupStatusWatcherState>(
      builder: (context, state) => AnimatedSize(
        duration: Durations.medium2,
        curve: Curves.easeOutCubic,
        child: state.isReminderDue
            ? _Card(lastExport: state.lastExport)
            : const SizedBox(width: double.infinity),
      ),
    );
  }
}

class _Card extends StatelessWidget {
  const _Card({required this.lastExport});

  final DateTime? lastExport;

  String _since() {
    final last = lastExport;
    if (last == null) return '';
    final clock = Locator.clock;
    final day = LocalDate.of(last.add(clock.currentUtcOffset()));
    final ago = DateLabels.lastDay(day, LocalMoment.now(clock).date);
    return 'Your last backup was ${ago.toLowerCase()}. ';
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Padding(
      padding: const EdgeInsets.only(bottom: OrbitSpacing.lg),
      child: Container(
        padding: const EdgeInsets.fromLTRB(
          OrbitSpacing.lg,
          OrbitSpacing.lg,
          OrbitSpacing.sm,
          OrbitSpacing.xs,
        ),
        decoration: BoxDecoration(
          color: colors.accentSoft,
          borderRadius: OrbitRadii.lgAll,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(Icons.shield_outlined, color: colors.accent),
                const SizedBox(width: OrbitSpacing.sm),
                Expanded(
                  child: Text(
                    lastExport == null
                        ? 'Make your first backup'
                        : 'Time for a backup',
                    style: context.text.titleMedium?.copyWith(
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: OrbitSpacing.xs),
            Padding(
              padding: const EdgeInsets.only(right: OrbitSpacing.sm),
              child: Text(
                '${_since()}Everything lives only on this phone; a backup '
                'keeps it if the phone is lost.',
                style: context.text.bodyMedium,
              ),
            ),
            Align(
              alignment: Alignment.centerRight,
              child: Wrap(
                spacing: OrbitSpacing.xs,
                children: [
                  TextButton(
                    onPressed: () => unawaited(
                      context.read<BackupStatusWatcherCubit>().snooze(),
                    ),
                    child: const Text('Not now'),
                  ),
                  TextButton(
                    onPressed: () => unawaited(showExportBackupSheet(context)),
                    child: const Text('Back up'),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
