import 'package:meta/meta.dart';
import 'package:orbit_core/src/domain/backup/backup.dart';

/// A device this one is paired with (vault: D041).
@immutable
final class PairedDevice {
  const PairedDevice({
    required this.deviceId,
    required this.name,
    this.lastSyncAt,
  });

  final String deviceId;
  final String name;

  /// When the last sync with it finished; null before the first.
  final DateTime? lastSyncAt;

  @override
  bool operator ==(Object other) =>
      other is PairedDevice &&
      other.deviceId == deviceId &&
      other.name == name &&
      other.lastSyncAt == lastSyncAt;

  @override
  int get hashCode => Object.hash(deviceId, name, lastSyncAt);
}

/// Where a device was found on the network.
@immutable
final class SyncAddress {
  const SyncAddress(this.host, this.port);

  final String host;
  final int port;

  @override
  String toString() => '$host:$port';

  @override
  bool operator ==(Object other) =>
      other is SyncAddress && other.host == host && other.port == port;

  @override
  int get hashCode => Object.hash(host, port);
}

/// How a finished sync went.
@immutable
final class SyncResult {
  const SyncResult({required this.peerName, required this.received});

  final String peerName;

  /// What changed on this device.
  final MergeSummary received;
}
