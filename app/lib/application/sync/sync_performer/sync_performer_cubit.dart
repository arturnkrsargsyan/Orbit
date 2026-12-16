import 'dart:developer';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:injectable/injectable.dart';
import 'package:orbit/application/sync/sync_device.dart';
import 'package:orbit/application/sync/sync_discovery.dart';
import 'package:orbit_core/orbit_core.dart';

part 'sync_performer_cubit.freezed.dart';
part 'sync_performer_state.dart';

/// Pairs this phone with a PC, syncs with it, and forgets devices
/// (vault: D041).
@injectable
class SyncPerformerCubit extends Cubit<SyncPerformerState> {
  SyncPerformerCubit(this._client, this._sync, this._device, this._discovery)
    : super(const SyncPerformerState.idle());

  final ISyncClient _client;
  final ISyncRepository _sync;
  final SyncDevice _device;
  final SyncDiscovery _discovery;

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

  /// Syncs with the paired PC: at its last address, and if that doesn't
  /// answer, wherever discovery finds it (vault: D041).
  Future<void> syncNow() async {
    if (_busy) return;
    emit(const SyncPerformerState.syncing());
    final name = await _device.name();
    var result = await _client.sync(deviceName: name);
    if (result.getLeft().toNullable() case SyncConnectionFailure(
      problem: SyncConnectionProblem.unreachable,
    )) {
      final found = await _lookFor();
      if (found.isNotEmpty) {
        result = await _client.sync(deviceName: name, found: found);
      }
    }
    if (isClosed) return;
    emit(
      result.match(
        (failure) => _failed('Sync', failure),
        SyncPerformerState.synced,
      ),
    );
  }

  Future<List<SyncAddress>> _lookFor() async {
    final paired = await _sync.watchPaired().first;
    final pc = paired.toNullable()?.firstOrNull;
    return pc == null ? const [] : _discovery.find(pc.deviceId);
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
