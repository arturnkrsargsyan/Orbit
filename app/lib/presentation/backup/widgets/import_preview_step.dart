import 'package:material_ui/material_ui.dart';
import 'package:orbit/presentation/backup/widgets/backup_labels.dart';
import 'package:orbit/presentation/backup/widgets/backup_note.dart';
import 'package:orbit/presentation/backup/widgets/backup_step.dart';
import 'package:orbit/presentation/core/extensions/context_x.dart';
import 'package:orbit/presentation/core/theme/theme.dart';
import 'package:orbit_core/orbit_core.dart';

/// What an opened backup holds, before anything changes.
class ImportPreviewStep extends StatelessWidget {
  const ImportPreviewStep({
    required this.preview,
    required this.today,
    required this.utcOffset,
    required this.onMerge,
    required this.onCancel,
    super.key,
  });

  final BackupPreview preview;
  final LocalDate today;

  /// The device's offset from UTC, for the day it was made.
  final Duration utcOffset;
  final VoidCallback onMerge;
  final VoidCallback onCancel;

  /// Soft enough to read as a tag, not a button.
  static const double _pillWash = 0.14;

  @override
  Widget build(BuildContext context) {
    final counts = BackupLabels.counts(preview.counts);
    final accent = context.colors.accent;
    return BackupStep(
      icon: Icons.inventory_2_outlined,
      title: 'Import this backup?',
      actions: [
        FilledButton(onPressed: onMerge, child: const Text('Merge')),
        TextButton(onPressed: onCancel, child: const Text('Cancel')),
      ],
      children: [
        Text(
          BackupLabels.made(preview, today, utcOffset),
          style: context.text.bodyMedium?.copyWith(
            color: context.colors.textSecondary,
          ),
        ),
        const SizedBox(height: OrbitSpacing.md),
        if (counts.isEmpty)
          Text('It’s empty.', style: context.text.bodyLarge)
        else
          Wrap(
            spacing: OrbitSpacing.sm,
            runSpacing: OrbitSpacing.sm,
            children: [
              for (final count in counts)
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: OrbitSpacing.md,
                    vertical: OrbitSpacing.xs,
                  ),
                  decoration: BoxDecoration(
                    color: accent.withValues(alpha: _pillWash),
                    borderRadius: OrbitRadii.pillAll,
                  ),
                  child: Text(
                    count,
                    style: context.text.labelLarge?.copyWith(
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
            ],
          ),
        const SizedBox(height: OrbitSpacing.lg),
        const BackupNote(
          icon: Icons.merge_type,
          text:
              'Merging keeps the newest version of everything, from here or '
              'from the backup, so nothing you changed since is lost. '
              'Importing it again changes nothing.',
        ),
      ],
    );
  }
}
