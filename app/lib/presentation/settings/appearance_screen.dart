import 'dart:async';

import 'package:auto_route/auto_route.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';
import 'package:orbit/application/appearance/appearance_holder_cubit.dart';
import 'package:orbit/presentation/core/extensions/theme_preference_x.dart';
import 'package:orbit/presentation/settings/widgets/settings_card.dart';
import 'package:orbit/presentation/settings/widgets/settings_page.dart';
import 'package:orbit_core/orbit_core.dart';

/// Settings → Appearance: light, dark, or as the device is set.
@RoutePage()
class AppearanceScreen extends StatelessWidget {
  const AppearanceScreen({super.key});

  @override
  Widget build(BuildContext context) => SettingsPage(
    title: 'Appearance',
    children: [
      SettingsCard(
        children: [
          RadioGroup<ThemePreference>(
            groupValue: context.select(
              (AppearanceHolderCubit cubit) => cubit.state.theme,
            ),
            onChanged: (theme) {
              if (theme == null) return;
              unawaited(context.read<AppearanceHolderCubit>().setTheme(theme));
            },
            child: Column(
              children: [
                for (final option in ThemePreference.values)
                  RadioListTile(
                    value: option,
                    title: Text(option.label),
                    subtitle: option == ThemePreference.system
                        ? const Text('Light or dark, as this device is set')
                        : null,
                  ),
              ],
            ),
          ),
        ],
      ),
    ],
  );
}
