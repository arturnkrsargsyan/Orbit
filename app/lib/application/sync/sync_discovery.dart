import 'package:orbit_core/orbit_core.dart';

/// Finding Orbit on the local network (vault: D041): the PC announces
/// itself, the phone looks for it. Behind an interface, so tests need no
/// plugins.
abstract interface class SyncDiscovery {
  /// The service Orbit announces, for iOS's declared Bonjour services too.
  static const String serviceType = '_orbit._tcp';

  /// Announces this PC as [deviceId], listening on [port].
  Future<void> announce({
    required String deviceId,
    required String name,
    required int port,
  });

  Future<void> stopAnnouncing();

  /// Where [deviceId] answers on the network, looking for up to [within].
  Future<List<SyncAddress>> find(String deviceId, {Duration within});
}
