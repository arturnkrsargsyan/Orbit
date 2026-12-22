import 'package:auto_route/auto_route.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';
import 'package:orbit/di/locator.dart';
import 'package:orbit/presentation/settings/widgets/settings_card.dart';
import 'package:orbit/presentation/settings/widgets/settings_note.dart';
import 'package:orbit/presentation/settings/widgets/settings_page.dart';
import 'package:orbit/presentation/sync/widgets/sync_tiles.dart';

/// Settings → Sync: pairing, syncing now, and forgetting a device
/// (vault: D041, D056).
@RoutePage()
class SyncScreen extends StatelessWidget implements AutoRouteWrapper {
  const SyncScreen({super.key});

  @override
  Widget wrappedRoute(BuildContext context) => BlocProvider(
    create: (_) => Locator.syncPeersWatcherCubit..start(),
    child: this,
  );

  @override
  Widget build(BuildContext context) => const SettingsPage(
    title: 'Sync',
    children: [
      SettingsCard(
        children: [
          SyncTiles(),
          SettingsNote(
            'Keeps Orbit the same on your phone and your PC, straight from '
            'one to the other over your home Wi-Fi.',
          ),
        ],
      ),
    ],
  );
}
