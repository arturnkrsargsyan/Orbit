import 'dart:async';

import 'package:auto_route/auto_route.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';
import 'package:orbit/application/mood_widget/widget_setup.dart';
import 'package:orbit/application/reminders/reminder_settings_holder/reminder_settings_holder_cubit.dart';
import 'package:orbit/di/locator.dart';
import 'package:orbit/presentation/reminders/widgets/check_ins_card.dart';
import 'package:orbit/presentation/reminders/widgets/daily_reminders_card.dart';
import 'package:orbit/presentation/settings/widgets/on_resume.dart';
import 'package:orbit/presentation/settings/widgets/settings_card.dart';
import 'package:orbit/presentation/settings/widgets/settings_page.dart';

/// Settings → Reminders (vault: D047, D056): a card each for daily times,
/// random check-ins and the follow-up after a low mood, and on top what
/// keeps them from coming, if anything does. Phones only.
@RoutePage()
class RemindersScreen extends StatelessWidget implements AutoRouteWrapper {
  const RemindersScreen({super.key});

  @override
  Widget wrappedRoute(BuildContext context) => BlocProvider(
    create: (_) => Locator.reminderSettingsHolderCubit..load(),
    child: this,
  );

  static bool _needsAutostart(AutostartState state) =>
      state == AutostartState.blocked || state == AutostartState.unknown;

  @override
  Widget build(BuildContext context) {
    final cubit = context.watch<ReminderSettingsHolderCubit>();
    final state = cubit.state;
    final settings = state.settings;
    return OnResume(
      // Back from the phone's settings, where notifications or Autostart
      // may have been allowed.
      onResume: () => unawaited(cubit.load()),
      child: SettingsPage(
        title: 'Reminders',
        children: [
          if (state.isLoaded) ...[
            if (state.notificationsBlocked)
              const SettingsCard(
                children: [
                  ListTile(
                    leading: Icon(Icons.notifications_off_outlined),
                    title: Text('Notifications are off for Orbit'),
                    subtitle: Text(
                      'Allow them in your phone’s settings, then come back.',
                    ),
                  ),
                ],
              ),
            if (settings.anyOn && _needsAutostart(state.autostart))
              SettingsCard(
                children: [
                  ListTile(
                    leading: const Icon(Icons.touch_app_outlined),
                    title: const Text('Allow Autostart'),
                    subtitle: const Text(
                      'Without it this phone may hold reminders back',
                    ),
                    onTap: () => unawaited(cubit.openAutostart()),
                  ),
                ],
              ),
            DailyRemindersCard(settings: settings),
            CheckInsCard(settings: settings),
            SettingsCard(
              children: [
                SwitchListTile(
                  secondary: const Icon(Icons.favorite_border),
                  title: const Text('After a low mood'),
                  subtitle: const Text('Asks again about 3 hours later'),
                  value: settings.followUpOn,
                  onChanged: (on) => unawaited(cubit.setFollowUp(on: on)),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}
