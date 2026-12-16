import 'package:orbit_core/src/domain/core/result.dart';
import 'package:orbit_core/src/domain/sync/paired_device.dart';
import 'package:orbit_core/src/domain/sync/pairing_code.dart';

/// The phone's side of sync: pairs with one PC and syncs with it
/// (vault: D041).
abstract interface class ISyncClient {
  /// Pairs with the PC that showed [code], replacing any earlier PC.
  FutureResult<PairedDevice> pair(
    PairingCode code, {
    required String deviceName,
  });

  /// Syncs with the paired PC: its last address first, then [found] (where
  /// discovery saw it). Fails with `SyncConnectionFailure` or
  /// `SyncRefusedFailure`.
  FutureResult<SyncResult> sync({
    required String deviceName,
    List<SyncAddress> found = const [],
  });
}
