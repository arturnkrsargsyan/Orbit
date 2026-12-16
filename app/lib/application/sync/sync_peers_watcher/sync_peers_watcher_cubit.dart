import 'dart:async';
import 'dart:developer';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:injectable/injectable.dart';
import 'package:orbit/application/sync/sync_device.dart';
import 'package:orbit_core/orbit_core.dart';

part 'sync_peers_watcher_cubit.freezed.dart';
part 'sync_peers_watcher_state.dart';

/// The devices this one is paired with, and which side it plays
/// (vault: D041).
@injectable
class SyncPeersWatcherCubit extends Cubit<SyncPeersWatcherState> {
  SyncPeersWatcherCubit(this._sync, SyncDevice device)
    : super(SyncPeersWatcherState(role: device.role));

  final ISyncRepository _sync;
  StreamSubscription<Result<List<PairedDevice>>>? _subscription;

  void start() {
    unawaited(_subscription?.cancel());
    _subscription = _sync.watchPaired().listen(
      (result) => result.match(
        // Without the list Settings just shows how to pair.
        (failure) => log('Paired devices: ${failure.message}'),
        (devices) => emit(state.copyWith(isLoaded: true, devices: devices)),
      ),
    );
  }

  @override
  Future<void> close() async {
    await _subscription?.cancel();
    return super.close();
  }
}
