import 'dart:async';

import 'package:auto_route/auto_route.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';
import 'package:orbit/application/mood_widget/widget_setup.dart';
import 'package:orbit/application/mood_widget/widget_setup_holder/widget_setup_holder_cubit.dart';
import 'package:orbit/di/locator.dart';
import 'package:orbit/presentation/mood_widget/widget_how_to.dart';
import 'package:orbit/presentation/settings/widgets/on_resume.dart';
import 'package:orbit/presentation/settings/widgets/settings_card.dart';
import 'package:orbit/presentation/settings/widgets/settings_page.dart';

/// Settings → Widget (vault: D043, D056): placing the home-screen widget,
/// and on Xiaomi phones, Autostart.
@RoutePage()
class WidgetSetupScreen extends StatelessWidget implements AutoRouteWrapper {
  const WidgetSetupScreen({super.key});

  @override
  Widget wrappedRoute(BuildContext context) => BlocProvider(
    create: (_) => Locator.widgetSetupHolderCubit..load(),
    child: this,
  );

  @override
  Widget build(BuildContext context) {
    final cubit = context.watch<WidgetSetupHolderCubit>();
    final state = cubit.state;
    return OnResume(
      // Back from the launcher or the Autostart page.
      onResume: () => unawaited(cubit.load()),
      child: SettingsPage(
        title: 'Widget',
        children: [
          if (state.isLoaded)
            SettingsCard(
              children: [
                ListTile(
                  leading: const Icon(Icons.widgets_outlined),
                  title: const Text('Add to home screen'),
                  subtitle: Text(_placeLine(state)),
                  onTap: state.canPin ? () => unawaited(cubit.pin()) : null,
                ),
                if (state.autostart != AutostartState.notNeeded)
                  ListTile(
                    leading: const Icon(Icons.touch_app_outlined),
                    title: const Text('Allow Autostart'),
                    subtitle: Text(_autostartLine(state.autostart)),
                    trailing: state.autostart == AutostartState.allowed
                        ? const Icon(Icons.check)
                        : null,
                    onTap: () => unawaited(cubit.openAutostart()),
                  ),
              ],
            ),
        ],
      ),
    );
  }

  static String _placeLine(WidgetSetupHolderState state) {
    if (state.onHomeScreen) return 'It’s on your home screen';
    if (state.canPin) return 'Log your mood in one tap';
    return widgetHowTo(defaultTargetPlatform);
  }

  static String _autostartLine(AutostartState state) => switch (state) {
    AutostartState.allowed => 'On: widget taps reach Orbit',
    AutostartState.blocked =>
      'Off: this phone blocks widget taps until it’s on',
    _ => 'This phone blocks widget taps unless it’s on',
  };
}
