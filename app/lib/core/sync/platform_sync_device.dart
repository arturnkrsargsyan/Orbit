import 'package:device_info_plus/device_info_plus.dart';
import 'package:flutter/foundation.dart';
import 'package:injectable/injectable.dart';
import 'package:orbit/application/sync/sync_device.dart';

/// [SyncDevice] from the platform and device_info_plus.
@LazySingleton(as: SyncDevice)
class PlatformSyncDevice implements SyncDevice {
  String? _name;

  @override
  SyncRole get role => switch (defaultTargetPlatform) {
    TargetPlatform.android || TargetPlatform.iOS => SyncRole.client,
    _ => SyncRole.host,
  };

  @override
  Future<String> name() async => _name ??= await _read();

  static Future<String> _read() async {
    final info = DeviceInfoPlugin();
    final name = switch (defaultTargetPlatform) {
      TargetPlatform.android => (await info.androidInfo).model,
      TargetPlatform.iOS => (await info.iosInfo).modelName,
      TargetPlatform.windows => (await info.windowsInfo).computerName,
      TargetPlatform.macOS => (await info.macOsInfo).computerName,
      _ => '',
    };
    return name.trim().isEmpty ? 'Orbit device' : name.trim();
  }
}
