import 'package:auto_route/auto_route.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';
import 'package:orbit/di/locator.dart';
import 'package:orbit/presentation/about/widgets/about_header.dart';
import 'package:orbit/presentation/about/widgets/privacy_point.dart';
import 'package:orbit/presentation/core/router/app_router.gr.dart';
import 'package:orbit/presentation/settings/widgets/sample_data_tile.dart';
import 'package:orbit/presentation/settings/widgets/settings_card.dart';
import 'package:orbit/presentation/settings/widgets/settings_page.dart';
import 'package:orbit/presentation/settings/widgets/settings_row.dart';

/// What Orbit is, its version, privacy in short, and the developer tools
/// (vault: Basic screens, Privacy, D056).
@RoutePage()
class AboutScreen extends StatelessWidget implements AutoRouteWrapper {
  const AboutScreen({super.key});

  @override
  Widget wrappedRoute(BuildContext context) => MultiBlocProvider(
    providers: [
      // Sample data replaces everything: it says how old the last backup is
      // and that paired devices will bring the old data back. Not lazy:
      // nothing on the page shows either, so they'd be read too late.
      BlocProvider(
        lazy: false,
        create: (_) => Locator.backupStatusWatcherCubit..start(),
      ),
      BlocProvider(
        lazy: false,
        create: (_) => Locator.syncPeersWatcherCubit..start(),
      ),
    ],
    child: this,
  );

  @override
  Widget build(BuildContext context) => SettingsPage(
    title: 'About',
    children: [
      const AboutHeader(),
      const SettingsCard(
        title: 'Privacy',
        children: [
          PrivacyPoint(
            icon: Icons.phone_android_outlined,
            title: 'Everything stays on this device',
            detail:
                'No account, no cloud. Your moods, people and notes live '
                'only here.',
          ),
          PrivacyPoint(
            icon: Icons.visibility_off_outlined,
            title: 'Nothing is tracked',
            detail:
                'No analytics, no crash reports, no internet needed. Syncing '
                'your own devices uses only your home Wi-Fi.',
          ),
          PrivacyPoint(
            icon: Icons.key_outlined,
            title: 'Backups go only where you send them',
            detail:
                'Protected with a password by default. Orbit keeps the '
                'password nowhere.',
          ),
          PrivacyPoint(
            icon: Icons.lock_outline,
            title: 'Your phone’s lock keeps it safe',
            detail:
                'Orbit has no lock of its own: anyone using your unlocked '
                'phone can open it.',
          ),
        ],
      ),
      SettingsCard(
        title: 'Developer',
        children: [
          // In release builds too, for trying a real build with data
          // (owner, 2026-12-14).
          const SampleDataTile(),
          if (kDebugMode)
            SettingsRow(
              icon: Icons.palette_outlined,
              title: 'Theme preview',
              onTap: () => context.router.push(const ThemePreviewRoute()),
            ),
        ],
      ),
    ],
  );
}
