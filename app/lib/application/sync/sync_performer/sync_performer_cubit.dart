import 'dart:developer';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:injectable/injectable.dart';
import 'package:orbit/application/sync/sync_device.dart';
import 'package:orbit_core/orbit_core.dart';

part 'sync_performer_cubit.freezed.dart';
part 'sync_performer_state.dart';

/// Pairs this phone with a PC, syncs with it, and forgets devices
/// (vault: D041).
@injectable
class SyncPerformerCubit extends Cubit<SyncPerformerState> {
  SyncPerformerCubit(this._client, this._sync, this._device)
    : super(const SyncPerformerState.idle());

  final ISyncClient _client;
  final ISyncRepository _sync;
  final SyncDevice _device;

  bool get _busy => state is _Pairing || state is _Syncing;

  /// Pairs with the PC in [scanned] (a QR code's text), then syncs.
  Future<void> pair(String scanned) async {
    if (_busy) return;
    final code = PairingCode.tryParse(scanned);
    if (code == null) {
      emit(
        const SyncPerformerState.failure(
          'That isn’t an Orbit code. On the PC, open Settings → Sync → '
          'Pair a phone.',
        ),
      );
      return;
    }
    emit(const SyncPerformerState.pairing());
    final result = await _client.pair(code, deviceName: await _device.name());
    if (isClosed) return;
    await result.match((failure) async => emit(_failed('Pairing', failure)), (
      pc,
    ) async {
      emit(SyncPerformerState.paired(pc.name));
      await syncNow();
    });
  }

  /// Syncs with the paired PC; [found] is where discovery saw it.
  Future<void> syncNow({List<SyncAddress> found = const []}) async {
    if (_busy) return;
    emit(const SyncPerformerState.syncing());
    final result = await _client.sync(
      deviceName: await _device.name(),
      found: found,
    );
    if (isClosed) return;
    emit(
      result.match(
        (failure) => _failed('Sync', failure),
        SyncPerformerState.synced,
      ),
    );
  }

  Future<void> forget(PairedDevice device) async {
    final result = await _sync.forget(device.deviceId);
    if (isClosed) return;
    emit(
      result.match(
        (failure) => _failed('Forget', failure),
        (_) => SyncPerformerState.forgotten(device.name),
      ),
    );
  }

  /// Connection problems and refusals are already said in plain words;
  /// anything else gets a general line.
  static SyncPerformerState _failed(String what, Failure failure) {
    log('$what: ${failure.message}');
    return SyncPerformerState.failure(switch (failure) {
      SyncConnectionFailure() || SyncRefusedFailure() => failure.message,
      _ => 'Something went wrong. Please try again.',
    });
  }
}
