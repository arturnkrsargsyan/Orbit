import 'dart:async';

import 'package:auto_route/auto_route.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';
import 'package:orbit/application/appearance/appearance_holder_cubit.dart';
import 'package:orbit/di/locator.dart';
import 'package:orbit/presentation/core/extensions/theme_preference_x.dart';
import 'package:orbit/presentation/core/router/app_router.gr.dart';
import 'package:orbit/presentation/core/theme/theme.dart';
import 'package:orbit/presentation/core/ui/layout/readable_width.dart';
import 'package:orbit/presentation/core/ui/widgets/section_label.dart';
import 'package:orbit/presentation/mood_widget/widget_setup_tiles.dart';
import 'package:orbit/presentation/reminders/reminder_tiles.dart';
import 'package:orbit/presentation/settings/widgets/backup_tiles.dart';
import 'package:orbit/presentation/settings/widgets/clear_all_tile.dart';
import 'package:orbit/presentation/settings/widgets/sample_data_tile.dart';
import 'package:orbit/presentation/sync/widgets/sync_tiles.dart';
import 'package:orbit_core/orbit_core.dart';

/// Appearance, sync, the widget, reminders, backup, your data (tags, clear
/// all), about, and the developer tools (vault: Basic screens, D038, D047,
/// D049).
@RoutePage()
class SettingsScreen extends StatelessWidget implements AutoRouteWrapper {
  const SettingsScreen({super.key});

  @override
  Widget wrappedRoute(BuildContext context) => MultiBlocProvider(
    providers: [
      BlocProvider(create: (_) => Locator.backupStatusWatcherCubit..start()),
      // Sync's tiles and Clear all data both need the paired devices.
      BlocProvider(create: (_) => Locator.syncPeersWatcherCubit..start()),
    ],
    child: this,
  );

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Settings')),
      body: ListView(
        padding: const EdgeInsets.only(bottom: OrbitSpacing.xl)
            .readable(context),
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
          const SectionLabel('Sync'),
          const SyncTiles(),
          const WidgetSetupTiles(),
          const ReminderTiles(),
          const SectionLabel('Backup'),
          const BackupTiles(),
          const SectionLabel('Your data'),
          ListTile(
            leading: const Icon(Icons.sell_outlined),
            title: const Text('Tags'),
            subtitle: const Text(
              'Groups, roles, traits and more: order, add, '
              'rename, remove',
            ),
            trailing: const Icon(Icons.chevron_right),
            onTap: () => context.router.push(const TagsRoute()),
          ),
          const ClearAllTile(),
          const SectionLabel('About'),
          ListTile(
            leading: const Icon(Icons.info_outline),
            title: const Text('About Orbit'),
            subtitle: const Text('Version and privacy'),
            trailing: const Icon(Icons.chevron_right),
            onTap: () => context.router.push(const AboutRoute()),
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
          const SampleDataTile(),
        ],
      ),
    );
  }
}
