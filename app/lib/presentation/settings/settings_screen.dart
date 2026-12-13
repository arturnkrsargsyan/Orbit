import 'dart:async';

import 'package:auto_route/auto_route.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';
import 'package:orbit/application/appearance/appearance_holder_cubit.dart';
import 'package:orbit/application/developer/sample_data_performer_cubit.dart';
import 'package:orbit/di/locator.dart';
import 'package:orbit/presentation/core/extensions/theme_preference_x.dart';
import 'package:orbit/presentation/core/router/app_router.gr.dart';
import 'package:orbit/presentation/core/theme/theme.dart';
import 'package:orbit/presentation/core/ui/widgets/section_label.dart';
import 'package:orbit/presentation/settings/widgets/clear_all_dialog.dart';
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
          if (kDebugMode) ...[
            const SectionLabel('Developer'),
            ListTile(
              leading: const Icon(Icons.palette_outlined),
              title: const Text('Theme preview'),
              subtitle: const Text('The theme on sample screens'),
              trailing: const Icon(Icons.chevron_right),
              onTap: () => context.router.push(const ThemePreviewRoute()),
            ),
            ListTile(
              leading: const Icon(Icons.insights_outlined),
              title: const Text('Insights preview'),
              subtitle: const Text('Every insight as text, from your data'),
              trailing: const Icon(Icons.chevron_right),
              onTap: () => context.router.push(const InsightsPreviewRoute()),
            ),
            _SampleDataTile(
              title: 'Add sample moods',
              subtitle: 'Two weeks of made-up moods, for trying the screens',
              icon: Icons.auto_awesome_outlined,
              add: (cubit) => cubit.addSampleMoods(),
            ),
            _SampleDataTile(
              title: 'Add sample people',
              subtitle: '15 made-up people with tags and dates',
              icon: Icons.group_add_outlined,
              add: (cubit) => cubit.addSamplePeople(),
            ),
            _SampleDataTile(
              title: 'Add sample interactions',
              subtitle: '40 made-up interactions with your people',
              icon: Icons.forum_outlined,
              add: (cubit) => cubit.addSampleInteractions(),
            ),
            _SampleDataTile(
              title: 'Add sample connections',
              subtitle: '10 made-up connections between your people',
              icon: Icons.hub_outlined,
              add: (cubit) => cubit.addSampleConnections(),
            ),
            _SampleDataTile(
              title: 'Add sample plans',
              subtitle: '8 made-up plans: ahead, still open and ended',
              icon: Icons.event_note_outlined,
              add: (cubit) => cubit.addSamplePlans(),
            ),
            _SampleDataTile(
              title: 'Clear all data',
              subtitle: 'Deletes everything you logged; keeps appearance',
              icon: Icons.delete_forever_outlined,
              isDestructive: true,
              confirm: showClearAllDialog,
              add: (cubit) => cubit.clearAll(),
            ),
          ],
        ],
      ),
    );
  }
}

/// Debug only (vault: D018): one button that adds made-up data, or
/// clears it all.
class _SampleDataTile extends StatelessWidget {
  const _SampleDataTile({
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.add,
    this.confirm,
    this.isDestructive = false,
  });

  final String title;
  final String subtitle;
  final IconData icon;
  final Future<void> Function(SampleDataPerformerCubit cubit) add;

  /// Asked first, when set; false stops it.
  final Future<bool> Function(BuildContext context)? confirm;

  /// Red, for what can't be undone.
  final bool isDestructive;

  Future<void> _run(BuildContext context) async {
    final ask = confirm;
    if (ask != null && !await ask(context)) return;
    if (context.mounted) await add(context.read<SampleDataPerformerCubit>());
  }

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) => Locator.sampleDataPerformerCubit,
      child: BlocConsumer<SampleDataPerformerCubit, SampleDataPerformerState>(
        listener: (context, state) {
          final message = state.whenOrNull(
            success: (count, what) => 'Added $count sample $what',
            needsPeople: () => 'Add some people first',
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
