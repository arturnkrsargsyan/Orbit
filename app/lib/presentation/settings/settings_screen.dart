import 'dart:async';

import 'package:auto_route/auto_route.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';
import 'package:orbit/application/mood_widget/widget_setup_holder/widget_setup_holder_cubit.dart';
import 'package:orbit/application/reminders/reminder_settings_holder/reminder_settings_holder_cubit.dart';
import 'package:orbit/di/locator.dart';
import 'package:orbit/presentation/core/router/app_router.gr.dart';
import 'package:orbit/presentation/settings/widgets/appearance_row.dart';
import 'package:orbit/presentation/settings/widgets/backup_row.dart';
import 'package:orbit/presentation/settings/widgets/on_resume.dart';
import 'package:orbit/presentation/settings/widgets/reminders_row.dart';
import 'package:orbit/presentation/settings/widgets/settings_card.dart';
import 'package:orbit/presentation/settings/widgets/settings_page.dart';
import 'package:orbit/presentation/settings/widgets/settings_row.dart';
import 'package:orbit/presentation/settings/widgets/sync_row.dart';
import 'package:orbit/presentation/settings/widgets/widget_row.dart';

/// Three cards of one-line rows, each opening its own page (vault: D056).
@RoutePage()
class SettingsScreen extends StatelessWidget implements AutoRouteWrapper {
  const SettingsScreen({super.key});

  @override
  Widget wrappedRoute(BuildContext context) => MultiBlocProvider(
    providers: [
      BlocProvider(create: (_) => Locator.reminderSettingsHolderCubit..load()),
      BlocProvider(create: (_) => Locator.widgetSetupHolderCubit..load()),
      BlocProvider(create: (_) => Locator.backupStatusWatcherCubit..start()),
      BlocProvider(create: (_) => Locator.syncPeersWatcherCubit..start()),
    ],
    child: this,
  );

  @override
  Widget build(BuildContext context) => OnResume(
    onResume: () {
      unawaited(context.read<ReminderSettingsHolderCubit>().load());
      unawaited(context.read<WidgetSetupHolderCubit>().load());
    },
    child: SettingsPage(
      title: 'Settings',
      children: [
        const SettingsCard(
          title: 'Everyday',
          children: [RemindersRow(), WidgetRow(), AppearanceRow()],
        ),
        SettingsCard(
          title: 'Your data',
          children: [
            SettingsRow(
              icon: Icons.sell_outlined,
              title: 'Tags',
              onTap: () => context.router.push(const TagsRoute()),
            ),
            const BackupRow(),
            const SyncRow(),
          ],
        ),
        SettingsCard(
          title: 'Orbit',
          children: [
            SettingsRow(
              icon: Icons.info_outline,
              title: 'About',
              onTap: () => context.router.push(const AboutRoute()),
            ),
          ],
        ),
      ],
    ),
  );
}
