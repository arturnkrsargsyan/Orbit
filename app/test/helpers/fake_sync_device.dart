import 'package:orbit/application/sync/sync_device.dart';

/// A PC called "Desk PC" or a phone called "Pixel 8".
class FakeSyncDevice implements SyncDevice {
  const FakeSyncDevice(this.role);

  @override
  final SyncRole role;

  @override
  Future<String> name() async => role == SyncRole.host ? 'Desk PC' : 'Pixel 8';
}
