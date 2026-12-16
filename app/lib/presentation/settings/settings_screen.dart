import 'dart:async';

import 'package:auto_route/auto_route.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';
import 'package:orbit/application/appearance/appearance_holder_cubit.dart';
import 'package:orbit/application/developer/sample_data_performer_cubit.dart';
import 'package:orbit/di/locator.dart';
import 'package:orbit/presentation/backup/export_backup_sheet.dart';
import 'package:orbit/presentation/backup/import_backup_sheet.dart';
import 'package:orbit/presentation/core/extensions/theme_preference_x.dart';
import 'package:orbit/presentation/core/router/app_router.gr.dart';
import 'package:orbit/presentation/core/theme/theme.dart';
import 'package:orbit/presentation/core/ui/widgets/section_label.dart';
import 'package:orbit/presentation/settings/widgets/clear_all_dialog.dart';
import 'package:orbit/presentation/settings/widgets/sample_data_sheet.dart';
import 'package:orbit_core/orbit_core.dart';

@RoutePage()
class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Settings')),
      body: ListView(
        children: [
          const SectionLabel('Appearance'),
          Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: OrbitSpacing.screen,
            ),
            child:
                BlocSelector<
                  AppearanceHolderCubit,
                  AppearanceHolderState,
                  ThemePreference
                >(
                  selector: (state) => state.theme,
                  builder: (context, theme) => SegmentedButton<ThemePreference>(
                    showSelectedIcon: false,
                    segments: [
                      for (final option in ThemePreference.values)
                        ButtonSegment(value: option, label: Text(option.label)),
                    ],
                    selected: {theme},
                    onSelectionChanged: (selection) => unawaited(
                      context.read<AppearanceHolderCubit>().setTheme(
                        selection.single,
                      ),
                    ),
                  ),
                ),
          ),
          const SectionLabel('Backup'),
          ListTile(
            leading: const Icon(Icons.upload_file_outlined),
            title: const Text('Export a backup'),
            subtitle: const Text('Everything in one file, for safekeeping'),
            onTap: () => unawaited(showExportBackupSheet(context)),
          ),
          ListTile(
            leading: const Icon(Icons.download_outlined),
            title: const Text('Import a backup'),
            subtitle: const Text('Merge a .orbit file into this app'),
            onTap: () => unawaited(showImportBackupSheet(context)),
          ),
          const SectionLabel('Developer'),
          if (kDebugMode)
            ListTile(
              leading: const Icon(Icons.palette_outlined),
              title: const Text('Theme preview'),
              subtitle: const Text('The theme on sample screens'),
              trailing: const Icon(Icons.chevron_right),
              onTap: () => context.router.push(const ThemePreviewRoute()),
            ),
          // Sample data shows in release builds too, for trying a real
          // build with data (owner, 2026-12-14).
          _SampleDataTile(
            title: 'Add sample data',
            subtitle: 'Replaces everything with made-up data you choose',
            icon: Icons.auto_awesome_outlined,
            run: (context, cubit) async {
              final options = await showSampleDataSheet(context);
              if (options != null) await cubit.generate(options);
            },
          ),
          _SampleDataTile(
            title: 'Clear all data',
            subtitle: 'Deletes everything you logged; keeps appearance',
            icon: Icons.delete_forever_outlined,
            isDestructive: true,
            run: (context, cubit) async {
              if (await showClearAllDialog(context)) await cubit.clearAll();
            },
          ),
        ],
      ),
    );
  }
}

/// Developer tool (vault: D018): one button that replaces everything with
/// made-up data, or clears it all.
class _SampleDataTile extends StatelessWidget {
  const _SampleDataTile({
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.run,
    this.isDestructive = false,
  });

  final String title;
  final String subtitle;
  final IconData icon;

  /// Asks what's needed (options, a confirmation), then runs the cubit.
  final Future<void> Function(
    BuildContext context,
    SampleDataPerformerCubit cubit,
  )
  run;

  /// Red, for what can't be undone.
  final bool isDestructive;

  Future<void> _run(BuildContext context) =>
      run(context, context.read<SampleDataPerformerCubit>());

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) => Locator.sampleDataPerformerCubit,
      child: BlocConsumer<SampleDataPerformerCubit, SampleDataPerformerState>(
        listener: (context, state) {
          final message = state.whenOrNull(
            generated: (summary) => 'Sample data ready: $summary',
            cleared: () => 'All data cleared',
            failure: () => 'Couldn’t do that. Please try again.',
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
          final color = isDestructive
              ? Theme.of(context).colorScheme.error
              : null;
          return ListTile(
            leading: Icon(icon, color: color),
            title: Text(title, style: TextStyle(color: color)),
            subtitle: Text(subtitle),
            trailing: isBusy
                ? const SizedBox.square(
                    dimension: 20,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : null,
            onTap: isBusy ? null : () => unawaited(_run(context)),
          );
        },
      ),
    );
  }
}
