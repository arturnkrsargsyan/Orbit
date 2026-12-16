import 'package:orbit/application/sync/sync_discovery.dart';
import 'package:orbit_core/orbit_core.dart';

/// Discovery that answers at once with [found].
class FakeSyncDiscovery implements SyncDiscovery {
  FakeSyncDiscovery({this.found = const []});

  List<SyncAddress> found;

  /// The port announced, while announcing.
  int? announcedPort;
  int searches = 0;

  @override
  Future<void> announce({
    required String deviceId,
    required String name,
    required int port,
  }) async => announcedPort = port;

  @override
  Future<void> stopAnnouncing() async => announcedPort = null;

  @override
  Future<List<SyncAddress>> find(String deviceId, {Duration? within}) async {
    searches++;
    return found;
  }
}
