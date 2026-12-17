import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';
import 'package:orbit/application/welcome/welcome_setup_holder/welcome_setup_holder_cubit.dart';
import 'package:orbit/presentation/reminders/pick_reminder_time.dart';
import 'package:orbit_core/orbit_core.dart';

/// One daily reminder time on the welcome; tap to change it.
class WelcomeDailyTimeChip extends StatelessWidget {
  const WelcomeDailyTimeChip({required this.time, super.key});

  final ReminderTime time;

  Future<void> _change(BuildContext context) async {
    final cubit = context.read<WelcomeSetupHolderCubit>();
    final picked = await pickReminderTime(
      context,
      initial: time,
      helpText: 'Daily reminder',
    );
    if (picked != null) cubit.changeDailyTime(time, picked);
  }

  @override
  Widget build(BuildContext context) => ActionChip(
    avatar: const Icon(Icons.schedule),
    label: Text('$time'),
    tooltip: 'Change $time',
    onPressed: () => unawaited(_change(context)),
  );
}
