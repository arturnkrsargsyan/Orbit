import 'dart:async';

import 'package:auto_route/auto_route.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';
import 'package:orbit/application/sync/sync_device.dart';
import 'package:orbit/application/sync/sync_peers_watcher/sync_peers_watcher_cubit.dart';
import 'package:orbit/application/sync/sync_performer/sync_performer_cubit.dart';
import 'package:orbit/di/locator.dart';
import 'package:orbit/presentation/core/router/app_router.gr.dart';
import 'package:orbit/presentation/settings/widgets/settings_progress.dart';
import 'package:orbit/presentation/sync/pair_phone_sheet.dart';
import 'package:orbit/presentation/sync/widgets/auto_sync_tile.dart';
import 'package:orbit/presentation/sync/widgets/forget_device_dialog.dart';
import 'package:orbit/presentation/sync/widgets/paired_device_tile.dart';
import 'package:orbit/presentation/sync/widgets/sync_labels.dart';
import 'package:orbit_core/orbit_core.dart';

/// What Settings → Sync offers (vault: D041): on a PC, pairing phones and the
/// phones paired; on a phone, pairing with the PC and syncing with it.
class SyncTiles extends StatelessWidget {
  const SyncTiles({super.key});

  static void _say(BuildContext context, String message) =>
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(content: Text(message)));

  Future<void> _forget(BuildContext context, PairedDevice device) async {
    final performer = context.read<SyncPerformerCubit>();
    if (await showForgetDeviceDialog(context, name: device.name)) {
      await performer.forget(device);
    }
  }

  @override
  Widget build(BuildContext context) {
    // The paired devices come from the page (SyncPeersWatcherCubit).
    return BlocProvider(
      create: (_) => Locator.syncPerformerCubit,
      child: BlocListener<SyncPerformerCubit, SyncPerformerState>(
        listener: (context, state) {
          final message = state.whenOrNull(
            paired: (pc) => 'Paired with $pc',
            synced: SyncLabels.result,
            forgotten: (name) => 'Forgot $name',
            failure: (message) => message,
          );
          if (message != null) _say(context, message);
        },
        child: BlocBuilder<SyncPeersWatcherCubit, SyncPeersWatcherState>(
          builder: (context, peers) => Column(
            children: switch (peers.role) {
              SyncRole.host => _hostTiles(context, peers.devices),
              SyncRole.client => _clientTiles(context, peers.devices),
            },
          ),
        ),
      ),
    );
  }

  List<Widget> _hostTiles(BuildContext context, List<PairedDevice> phones) => [
    ListTile(
      leading: const Icon(Icons.qr_code_2),
      title: const Text('Pair a phone'),
      subtitle: const Text('Show a code to scan with Orbit on your phone'),
      onTap: () async {
        final phone = await showPairPhoneSheet(context);
        if (phone != null && context.mounted) {
          _say(context, 'Paired with $phone');
        }
      },
    ),
    for (final phone in phones)
      PairedDeviceTile(
        device: phone,
        onForget: () => unawaited(_forget(context, phone)),
      ),
  ];

  List<Widget> _clientTiles(BuildContext context, List<PairedDevice> pcs) {
    final pc = pcs.firstOrNull;
    if (pc == null) {
      return [
        BlocBuilder<SyncPerformerCubit, SyncPerformerState>(
          builder: (context, state) {
            // After the scan, while the phone reaches the PC.
            final pairing = state.maybeWhen(
              pairing: () => true,
              orElse: () => false,
            );
            return ListTile(
              leading: const Icon(Icons.qr_code_scanner),
              title: const Text('Pair with your PC'),
              subtitle: Text(
                pairing ? 'Pairing…' : 'Scan the code Orbit shows on your PC',
              ),
              trailing: pairing ? const SettingsProgress() : null,
              onTap: pairing
                  ? null
                  : () async {
                      final performer = context.read<SyncPerformerCubit>();
                      final scanned = await context.router.push<String>(
                        const PairScanRoute(),
                      );
                      if (scanned != null) await performer.pair(scanned);
                    },
            );
          },
        ),
      ];
    }
    return [
      BlocBuilder<SyncPerformerCubit, SyncPerformerState>(
        builder: (context, state) {
          final busy = state.maybeWhen(
            pairing: () => true,
            syncing: () => true,
            orElse: () => false,
          );
          return ListTile(
            leading: const Icon(Icons.computer_outlined),
            title: Text(pc.name),
            subtitle: Text(
              SyncLabels.lastSynced(pc.lastSyncAt, Locator.clock.nowUtc()),
            ),
            trailing: busy
                ? const SettingsProgress()
                : TextButton(
                    onPressed: () =>
                        unawaited(context.read<SyncPerformerCubit>().syncNow()),
                    child: const Text('Sync now'),
                  ),
          );
        },
      ),
      const AutoSyncTile(),
      ListTile(
        leading: const Icon(Icons.link_off),
        title: const Text('Forget this PC'),
        subtitle: const Text('To pair with another one'),
        onTap: () => unawaited(_forget(context, pc)),
      ),
    ];
  }
}
