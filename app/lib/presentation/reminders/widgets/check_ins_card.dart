import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';
import 'package:orbit/application/reminders/reminder_settings_holder/reminder_settings_holder_cubit.dart';
import 'package:orbit/presentation/reminders/pick_reminder_time.dart';
import 'package:orbit/presentation/reminders/widgets/check_ins_per_day_tile.dart';
import 'package:orbit/presentation/settings/widgets/settings_card.dart';
import 'package:orbit_core/orbit_core.dart';

/// Reminders at random moments. Its switch opens how many, and between
/// which hours.
class CheckInsCard extends StatelessWidget {
  const CheckInsCard({required this.settings, super.key});

  final ReminderSettings settings;

  /// Start, then end; an end before the start is explained, not saved.
  Future<void> _changeWindow(BuildContext context) async {
    final cubit = context.read<ReminderSettingsHolderCubit>();
    final start = await pickReminderTime(
      context,
      initial: settings.windowStart,
      helpText: 'Check-ins from',
    );
    if (start == null || !context.mounted) return;
    final end = await pickReminderTime(
      context,
      initial: settings.windowEnd,
      helpText: 'Check-ins until',
    );
    if (end == null || !context.mounted) return;
    if (start.compareTo(end) >= 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('The end needs to be after the start.')),
      );
      return;
    }
    await cubit.setWindow(start, end);
  }

  @override
  Widget build(BuildContext context) {
    final cubit = context.read<ReminderSettingsHolderCubit>();
    return SettingsCard(
      children: [
        SwitchListTile(
          secondary: const Icon(Icons.shuffle),
          title: const Text('Random check-ins'),
          subtitle: const Text('At a different moment each day'),
          value: settings.checkInsOn,
          onChanged: (on) => unawaited(cubit.setCheckIns(on: on)),
        ),
        if (settings.checkInsOn) ...[
          CheckInsPerDayTile(
            count: settings.checkInsPerDay,
            onChanged: (n) => unawaited(cubit.setCheckInsPerDay(n)),
          ),
          ListTile(
            leading: const Icon(Icons.wb_twilight),
            title: const Text('Between'),
            subtitle: Text('${settings.windowStart} – ${settings.windowEnd}'),
            onTap: () => unawaited(_changeWindow(context)),
          ),
        ],
      ],
    );
  }
}
