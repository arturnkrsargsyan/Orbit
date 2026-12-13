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
            _SampleDataTile(
              title: 'Add sample moods',
              subtitle: 'Two weeks of made-up moods, for trying the screens',
              icon: Icons.auto_awesome_outlined,
              add: (cubit) => cubit.addSampleMoods(),
            ),
            _SampleDataTile(
              title: 'Add sample people',
              subtitle: '15 made-up people with tags, dates and goals',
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
          ],
        ],
      ),
    );
  }
}

/// Debug only (vault: D018): one button that adds made-up data.
class _SampleDataTile extends StatelessWidget {
  const _SampleDataTile({
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.add,
  });

  final String title;
  final String subtitle;
  final IconData icon;
  final Future<void> Function(SampleDataPerformerCubit cubit) add;

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) => Locator.sampleDataPerformerCubit,
      child: BlocConsumer<SampleDataPerformerCubit, SampleDataPerformerState>(
        listener: (context, state) {
          final message = state.whenOrNull(
            success: (count, what) => 'Added $count sample $what',
            needsPeople: () => 'Add some people first',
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
          return ListTile(
            leading: Icon(icon),
            title: Text(title),
            subtitle: Text(subtitle),
            trailing: isBusy
                ? const SizedBox.square(
                    dimension: 20,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : null,
            onTap: isBusy
                ? null
                : () =>
                      unawaited(add(context.read<SampleDataPerformerCubit>())),
          );
        },
      ),
    );
  }
}
