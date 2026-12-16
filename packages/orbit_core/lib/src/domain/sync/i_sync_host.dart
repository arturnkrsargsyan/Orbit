import 'package:orbit_core/src/domain/core/failure.dart';
import 'package:orbit_core/src/domain/core/result.dart';
import 'package:orbit_core/src/domain/sync/paired_device.dart';
import 'package:orbit_core/src/domain/sync/pairing_code.dart';

/// The PC's side of sync: listens while Orbit is open, pairs phones and
/// syncs with them as they connect (vault: D041).
abstract interface class ISyncHost {
  bool get isListening;

  /// The port listened on, once listening.
  int? get port;

  /// Starts listening; does nothing when already listening.
  FutureResult<void> start({required String deviceName});

  Future<void> stop();

  /// A fresh one-time code for the QR (listening first if needed). It
  /// replaces any open one and works once, for [pairingLifetime].
  FutureResult<PairingCode> openPairing({required String deviceName});

  /// Withdraws the open code, if any.
  void closePairing();

  /// Each phone paired, and each sync that finished or failed.
  Stream<SyncHostEvent> get events;
}

/// How long a pairing code works.
const Duration pairingLifetime = Duration(minutes: 5);

/// Something that happened with a phone.
sealed class SyncHostEvent {
  const SyncHostEvent(this.peerName);

  final String peerName;
}

final class PhonePaired extends SyncHostEvent {
  const PhonePaired(super.peerName);
}

final class PhoneSynced extends SyncHostEvent {
  const PhoneSynced(super.peerName, this.result);

  final SyncResult result;
}

final class PhoneSyncFailed extends SyncHostEvent {
  const PhoneSyncFailed(super.peerName, this.failure);

  final Failure failure;
}
