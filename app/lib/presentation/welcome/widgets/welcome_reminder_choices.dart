import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';
import 'package:orbit/application/welcome/welcome_setup_holder/welcome_setup_holder_cubit.dart';
import 'package:orbit/presentation/core/theme/theme.dart';
import 'package:orbit/presentation/reminders/pick_reminder_time.dart';

/// Which reminders "Turn on" turns on: the three kinds, and the daily
/// times to change right here. More in Settings later.
class WelcomeReminderChoices extends StatelessWidget {
  const WelcomeReminderChoices({super.key});

  @override
  Widget build(BuildContext context) {
    final cubit = context.read<WelcomeSetupHolderCubit>();
    final reminders = context.select(
      (WelcomeSetupHolderCubit c) => c.state.reminders,
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        CheckboxListTile(
          value: reminders.dailyOn,
          onChanged: (on) => cubit.setDaily(on: on ?? false),
          title: const Text('Morning and evening'),
          contentPadding: EdgeInsets.zero,
        ),
        if (reminders.dailyOn)
          Wrap(
            spacing: OrbitSpacing.sm,
            children: [
              for (final time in reminders.dailyTimes)
                ActionChip(
                  avatar: const Icon(Icons.schedule),
                  label: Text('$time'),
                  tooltip: 'Change $time',
                  onPressed: () => unawaited(() async {
                    final picked = await pickReminderTime(
                      context,
                      initial: time,
                      helpText: 'Daily reminder',
                    );
                    if (picked != null) cubit.changeDailyTime(time, picked);
                  }()),
                ),
            ],
          ),
        CheckboxListTile(
          value: reminders.checkInsOn,
          onChanged: (on) => cubit.setCheckIns(on: on ?? false),
          title: const Text('A random check-in or two'),
          contentPadding: EdgeInsets.zero,
        ),
        CheckboxListTile(
          value: reminders.followUpOn,
          onChanged: (on) => cubit.setFollowUp(on: on ?? false),
          title: const Text('Again later, after a low mood'),
          contentPadding: EdgeInsets.zero,
        ),
      ],
    );
  }
}
