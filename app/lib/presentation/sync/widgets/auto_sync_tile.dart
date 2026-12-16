import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';
import 'package:orbit/application/sync/sync_preference_holder/sync_preference_holder_cubit.dart';
import 'package:orbit/di/locator.dart';
import 'package:orbit_core/orbit_core.dart';

/// The phone's switch: sync on open by itself, or ask first.
class AutoSyncTile extends StatelessWidget {
  const AutoSyncTile({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) => Locator.syncPreferenceHolderCubit..load(),
      child: BlocBuilder<SyncPreferenceHolderCubit, SyncPreferenceHolderState>(
        builder: (context, state) {
          if (!state.isLoaded) return const SizedBox.shrink();
          final automatic = state.syncOnOpen == SyncOnOpen.automatically;
          return SwitchListTile(
            secondary: const Icon(Icons.sync),
            title: const Text('Sync automatically'),
            subtitle: Text(
              automatic
                  ? 'When Orbit opens, without asking'
                  : 'When Orbit opens, it asks first',
            ),
            value: automatic,
            onChanged: (on) => unawaited(
              context.read<SyncPreferenceHolderCubit>().choose(
                on ? SyncOnOpen.automatically : SyncOnOpen.ask,
              ),
            ),
          );
        },
      ),
    );
  }
}
