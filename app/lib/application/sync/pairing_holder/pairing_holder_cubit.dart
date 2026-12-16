import 'dart:async';
import 'dart:developer';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:injectable/injectable.dart';
import 'package:orbit/application/sync/sync_device.dart';
import 'package:orbit_core/orbit_core.dart';

part 'pairing_holder_cubit.freezed.dart';
part 'pairing_holder_state.dart';

/// The PC's pairing code while its QR is on screen, until a phone uses it
/// (vault: D041). Closing withdraws the code.
@injectable
class PairingHolderCubit extends Cubit<PairingHolderState> {
  PairingHolderCubit(this._host, this._device, this._clock)
    : super(const PairingHolderState.loading());

  final ISyncHost _host;
  final SyncDevice _device;
  final Clock _clock;
  StreamSubscription<SyncHostEvent>? _events;

  /// Shows a new code (replacing any earlier one).
  Future<void> open() async {
    _events ??= _host.events.listen((event) {
      if (event is PhonePaired) emit(PairingHolderState.paired(event.peerName));
    });
    emit(const PairingHolderState.loading());
    final result = await _host.openPairing(deviceName: await _device.name());
    if (isClosed) return;
    emit(
      result.match(
        (failure) {
          log('Pairing code: ${failure.message}');
          return const PairingHolderState.failure();
        },
        (code) => PairingHolderState.ready(
          code: code,
          expiresAt: _clock.nowUtc().add(pairingLifetime),
        ),
      ),
    );
  }

  @override
  Future<void> close() async {
    _host.closePairing();
    await _events?.cancel();
    return super.close();
  }
}
