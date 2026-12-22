import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';
import 'package:orbit/application/reminders/reminder_settings_holder/reminder_settings_holder_cubit.dart';
import 'package:orbit/presentation/reminders/pick_reminder_time.dart';
import 'package:orbit/presentation/reminders/widgets/daily_time_tile.dart';
import 'package:orbit/presentation/settings/widgets/settings_card.dart';
import 'package:orbit_core/orbit_core.dart';

/// Reminders at the same times every day. Its switch opens the times.
class DailyRemindersCard extends StatelessWidget {
  const DailyRemindersCard({required this.settings, super.key});

  final ReminderSettings settings;

  Future<void> _change(BuildContext context, ReminderTime time) async {
    final cubit = context.read<ReminderSettingsHolderCubit>();
    final picked = await pickReminderTime(
      context,
      initial: time,
      helpText: 'Daily reminder',
    );
    if (picked != null) await cubit.changeDailyTime(time, picked);
  }

  Future<void> _add(BuildContext context) async {
    final cubit = context.read<ReminderSettingsHolderCubit>();
    final picked = await pickReminderTime(
      context,
      initial: settings.dailyTimes.last,
      helpText: 'New daily reminder',
    );
    if (picked != null) await cubit.addDailyTime(picked);
  }

  @override
  Widget build(BuildContext context) {
    final cubit = context.read<ReminderSettingsHolderCubit>();
    final times = settings.dailyTimes;
    return SettingsCard(
      children: [
        SwitchListTile(
          secondary: const Icon(Icons.alarm),
          title: const Text('Daily reminders'),
          subtitle: const Text('At the times you choose'),
          value: settings.dailyOn,
          onChanged: (on) => unawaited(cubit.setDaily(on: on)),
        ),
        if (settings.dailyOn) ...[
          for (final time in times)
            DailyTimeTile(
              time: time,
              onTap: () => unawaited(_change(context, time)),
              onRemove: times.length > 1
                  ? () => unawaited(cubit.removeDailyTime(time))
                  : null,
            ),
          if (times.length < ReminderSettings.maxDailyTimes)
            ListTile(
              leading: const Icon(Icons.add),
              title: const Text('Add a time'),
              onTap: () => unawaited(_add(context)),
            ),
        ],
      ],
    );
  }
}
