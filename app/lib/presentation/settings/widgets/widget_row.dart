import 'dart:async';

import 'package:auto_route/auto_route.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';
import 'package:orbit/application/mood_widget/widget_setup.dart';
import 'package:orbit/application/mood_widget/widget_setup_holder/widget_setup_holder_cubit.dart';
import 'package:orbit/presentation/core/router/app_router.gr.dart';
import 'package:orbit/presentation/settings/widgets/settings_row.dart';

/// Opens the home-screen widget's page; hidden where there is no widget
/// (Windows).
class WidgetRow extends StatelessWidget {
  const WidgetRow({super.key});

  Future<void> _open(BuildContext context) async {
    final cubit = context.read<WidgetSetupHolderCubit>();
    await context.router.push(const WidgetSetupRoute());
    // The page keeps its own copy: read again what was changed there.
    await cubit.load();
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<WidgetSetupHolderCubit>().state;
    if (!state.isSupported) return const SizedBox.shrink();
    // Placed, but the phone swallows its taps.
    final isBlocked =
        state.onHomeScreen && state.autostart == AutostartState.blocked;
    return SettingsRow(
      icon: Icons.widgets_outlined,
      title: 'Widget',
      value: switch (state) {
        _ when !state.isLoaded => null,
        _ when isBlocked => 'Autostart off',
        _ => state.onHomeScreen ? 'Added' : 'Not added',
      },
      needsAttention: isBlocked,
      onTap: () => unawaited(_open(context)),
    );
  }
}
