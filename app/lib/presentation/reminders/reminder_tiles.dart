import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';
import 'package:orbit/application/mood_widget/widget_setup.dart';
import 'package:orbit/application/reminders/reminder_settings_holder/reminder_settings_holder_cubit.dart';
import 'package:orbit/di/locator.dart';
import 'package:orbit/presentation/core/ui/widgets/section_label.dart';
import 'package:orbit/presentation/reminders/check_ins_per_day_tile.dart';
import 'package:orbit/presentation/reminders/daily_time_tile.dart';
import 'package:orbit/presentation/reminders/pick_reminder_time.dart';
import 'package:orbit_core/orbit_core.dart';

/// Settings' reminders section (vault: D047): daily times, random
/// check-ins and the follow-up after a low mood. Phones only.
class ReminderTiles extends StatefulWidget {
  const ReminderTiles({super.key});

  @override
  State<ReminderTiles> createState() => _ReminderTilesState();
}

/// Stateful to read again on coming back from the phone's settings, where
/// notifications or Autostart may have been allowed.
class _ReminderTilesState extends State<ReminderTiles> {
  final _cubit = Locator.reminderSettingsHolderCubit..load();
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
    return BlocBuilder<
      ReminderSettingsHolderCubit,
      ReminderSettingsHolderState
    >(
      bloc: _cubit,
      builder: (context, state) {
        if (!state.isSupported || !state.isLoaded) {
          return const SizedBox.shrink();
        }
        final s = state.settings;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const SectionLabel('Reminders'),
            if (state.notificationsBlocked)
              const ListTile(
                leading: Icon(Icons.notifications_off_outlined),
                title: Text('Notifications are off for Orbit'),
                subtitle: Text(
                  'Allow them in your phone’s settings, then come back.',
                ),
              ),
            SwitchListTile(
              secondary: const Icon(Icons.alarm),
              title: const Text('Daily reminders'),
              subtitle: Text(_timesLine(s.dailyTimes)),
              value: s.dailyOn,
              onChanged: (on) => unawaited(_cubit.setDaily(on: on)),
            ),
            if (s.dailyOn) ...[
              for (final time in s.dailyTimes)
                DailyTimeTile(
                  time: time,
                  onTap: () => unawaited(_changeTime(time)),
                  onRemove: s.dailyTimes.length > 1
                      ? () => unawaited(_cubit.removeDailyTime(time))
                      : null,
                ),
              if (s.dailyTimes.length < ReminderSettings.maxDailyTimes)
                ListTile(
                  leading: const Icon(Icons.add),
                  title: const Text('Add a time'),
                  onTap: () => unawaited(_addTime(s.dailyTimes.last)),
                ),
            ],
            SwitchListTile(
              secondary: const Icon(Icons.shuffle),
              title: const Text('Random check-ins'),
              subtitle: Text(
                '${s.checkInsPerDay} a day, between ${s.windowStart} and '
                '${s.windowEnd}',
              ),
              value: s.checkInsOn,
              onChanged: (on) => unawaited(_cubit.setCheckIns(on: on)),
            ),
            if (s.checkInsOn) ...[
              CheckInsPerDayTile(
                count: s.checkInsPerDay,
                onChanged: (n) => unawaited(_cubit.setCheckInsPerDay(n)),
              ),
              ListTile(
                leading: const Icon(Icons.wb_twilight),
                title: const Text('Between'),
                subtitle: Text('${s.windowStart} – ${s.windowEnd}'),
                onTap: () => unawaited(_changeWindow(s)),
              ),
            ],
            SwitchListTile(
              secondary: const Icon(Icons.favorite_border),
              title: const Text('After a low mood'),
              subtitle: const Text('Asks again about 3 hours later'),
              value: s.followUpOn,
              onChanged: (on) => unawaited(_cubit.setFollowUp(on: on)),
            ),
            if (s.anyOn && _needsAutostart(state.autostart))
              ListTile(
                leading: const Icon(Icons.touch_app_outlined),
                title: const Text('Allow Autostart'),
                subtitle: const Text(
                  'Without it this phone may hold reminders back',
                ),
                onTap: () => unawaited(_cubit.openAutostart()),
              ),
          ],
        );
      },
    );
  }

  Future<void> _changeTime(ReminderTime time) async {
    final picked = await pickReminderTime(
      context,
      initial: time,
      helpText: 'Daily reminder',
    );
    if (picked != null) await _cubit.changeDailyTime(time, picked);
  }

  Future<void> _addTime(ReminderTime after) async {
    final picked = await pickReminderTime(
      context,
      initial: after,
      helpText: 'New daily reminder',
    );
    if (picked != null) await _cubit.addDailyTime(picked);
  }

  /// Start, then end; an end before the start is explained, not saved.
  Future<void> _changeWindow(ReminderSettings s) async {
    final start = await pickReminderTime(
      context,
      initial: s.windowStart,
      helpText: 'Check-ins from',
    );
    if (start == null || !mounted) return;
    final end = await pickReminderTime(
      context,
      initial: s.windowEnd,
      helpText: 'Check-ins until',
    );
    if (end == null || !mounted) return;
    if (start.compareTo(end) >= 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('The end needs to be after the start.')),
      );
      return;
    }
    await _cubit.setWindow(start, end);
  }

  static bool _needsAutostart(AutostartState state) =>
      state == AutostartState.blocked || state == AutostartState.unknown;

  /// "At 09:00 and 21:00", "At 08:00, 13:00 and 21:00".
  static String _timesLine(List<ReminderTime> times) {
    final labels = [for (final t in times) '$t'];
    if (labels.length == 1) return 'At ${labels.single}';
    return 'At ${labels.sublist(0, labels.length - 1).join(', ')} and '
        '${labels.last}';
  }
}
