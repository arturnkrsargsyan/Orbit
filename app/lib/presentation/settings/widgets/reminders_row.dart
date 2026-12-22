import 'dart:async';

import 'package:auto_route/auto_route.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';
import 'package:orbit/application/reminders/reminder_settings_holder/reminder_settings_holder_cubit.dart';
import 'package:orbit/presentation/core/router/app_router.gr.dart';
import 'package:orbit/presentation/reminders/reminder_labels.dart';
import 'package:orbit/presentation/settings/widgets/settings_row.dart';

/// Opens Reminders; hidden where there are none (Windows).
class RemindersRow extends StatelessWidget {
  const RemindersRow({super.key});

  Future<void> _open(BuildContext context) async {
    final cubit = context.read<ReminderSettingsHolderCubit>();
    await context.router.push(const RemindersRoute());
    // The page keeps its own copy: read again what was changed there.
    await cubit.load();
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<ReminderSettingsHolderCubit>().state;
    if (!state.isSupported) return const SizedBox.shrink();
    return SettingsRow(
      icon: Icons.notifications_none,
      title: 'Reminders',
      value: switch (state) {
        _ when !state.isLoaded => null,
        _ when state.notificationsBlocked => 'Notifications off',
        _ => ReminderLabels.summary(state.settings),
      },
      needsAttention: state.notificationsBlocked,
      onTap: () => unawaited(_open(context)),
    );
  }
}
