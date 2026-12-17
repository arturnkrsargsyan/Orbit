import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';
import 'package:orbit/application/mood_widget/widget_setup.dart';
import 'package:orbit/application/mood_widget/widget_setup_holder/widget_setup_holder_cubit.dart';
import 'package:orbit/di/locator.dart';
import 'package:orbit/presentation/core/ui/widgets/section_label.dart';
import 'package:orbit/presentation/mood_widget/widget_how_to.dart';

/// Settings' home-screen widget section (vault: D043): placing the widget,
/// and on Xiaomi phones, Autostart. Shown only where the widget exists.
class WidgetSetupTiles extends StatefulWidget {
  const WidgetSetupTiles({super.key});

  @override
  State<WidgetSetupTiles> createState() => _WidgetSetupTilesState();
}

/// Stateful to read again on coming back from the launcher or the
/// Autostart page.
class _WidgetSetupTilesState extends State<WidgetSetupTiles> {
  final _cubit = Locator.widgetSetupHolderCubit..load();
  late final _lifecycle = AppLifecycleListener(
    onResume: () => unawaited(_cubit.load()),
  );

  @override
  void initState() {
    super.initState();
    _lifecycle;
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    unawaited(_cubit.close());
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<WidgetSetupHolderCubit, WidgetSetupHolderState>(
      bloc: _cubit,
      builder: (context, state) {
        if (!state.isSupported || !state.isLoaded) {
          return const SizedBox.shrink();
        }
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const SectionLabel('Home-screen widget'),
            ListTile(
              leading: const Icon(Icons.widgets_outlined),
              title: const Text('Add to home screen'),
              subtitle: Text(_placeLine(state)),
              onTap: state.canPin ? () => unawaited(_cubit.pin()) : null,
            ),
            if (state.autostart != AutostartState.notNeeded)
              ListTile(
                leading: const Icon(Icons.touch_app_outlined),
                title: const Text('Allow Autostart'),
                subtitle: Text(_autostartLine(state.autostart)),
                trailing: state.autostart == AutostartState.allowed
                    ? const Icon(Icons.check)
                    : null,
                onTap: () => unawaited(_cubit.openAutostart()),
              ),
          ],
        );
      },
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
