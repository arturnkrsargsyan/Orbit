import 'dart:async';

import 'package:auto_route/auto_route.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';
import 'package:orbit/application/appearance/appearance_holder_cubit.dart';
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
          ],
        ],
      ),
    );
  }
}
