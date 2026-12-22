import 'package:orbit_core/orbit_core.dart';

/// Wording for sync (vault: D041).
abstract final class SyncLabels {
  /// "Last synced 5 min ago", "Not synced yet".
  static String lastSynced(DateTime? at, DateTime now) {
    if (at == null) return 'Not synced yet';
    final ago = now.difference(at);
    final when = switch (ago) {
      _ when ago.inMinutes < 1 => 'just now',
      _ when ago.inHours < 1 => '${ago.inMinutes} min ago',
      _ when ago.inDays < 1 => _count(ago.inHours, 'hour'),
      _ when ago.inDays == 1 => 'yesterday',
      _ => _count(ago.inDays, 'day'),
    };
    return 'Last synced $when';
  }

  /// "Desk PC", "2 devices", "Not paired".
  static String pairedWith(List<PairedDevice> devices) => switch (devices) {
    [] => 'Not paired',
    [final only] => only.name,
    _ => '${devices.length} devices',
  };

  /// "Synced with Desk PC: 3 new, 2 updated".
  static String result(SyncResult result) {
    final r = result.received;
    final parts = [
      if (r.added > 0) '${r.added} new',
      if (r.updated > 0) '${r.updated} updated',
    ];
    return 'Synced with ${result.peerName}: '
        '${parts.isEmpty ? 'nothing new' : parts.join(', ')}';
  }

  static String _count(int n, String unit) =>
      '$n ${n == 1 ? unit : '${unit}s'} ago';
}
