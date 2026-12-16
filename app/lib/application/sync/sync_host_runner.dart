import 'dart:async';
import 'dart:developer';

import 'package:injectable/injectable.dart';
import 'package:orbit/application/sync/sync_device.dart';
import 'package:orbit/application/sync/sync_discovery.dart';
import 'package:orbit_core/orbit_core.dart';

/// Keeps the PC listening and announced while a phone is paired
/// (vault: D041). Not before: listening is what makes Windows Firewall ask,
/// and nobody should be asked before they pair.
@lazySingleton
class SyncHostRunner {
  SyncHostRunner(
    this._host,
    this._sync,
    this._discovery,
    this._device,
    this._id,
  );

  final ISyncHost _host;
  final ISyncRepository _sync;
  final SyncDiscovery _discovery;
  final SyncDevice _device;
  final DeviceIdentity _id;
  StreamSubscription<Result<List<PairedDevice>>>? _paired;
  int? _announcedPort;

  void start() {
    _paired ??= _sync.watchPaired().listen(
      (result) => result.match(
        (failure) => log('Paired phones: ${failure.message}'),
        (phones) => unawaited(_follow(phones)),
      ),
    );
  }

  @disposeMethod
  Future<void> dispose() async {
    await _paired?.cancel();
    _paired = null;
  }

  Future<void> _follow(List<PairedDevice> phones) async {
    if (phones.isEmpty) {
      if (_announcedPort != null) await _discovery.stopAnnouncing();
      _announcedPort = null;
      return;
    }
    final name = await _device.name();
    final started = await _host.start(deviceName: name);
    final port = _host.port;
    if (started.isLeft() || port == null || port == _announcedPort) return;
    _announcedPort = port;
    await _discovery.announce(deviceId: _id.id, name: name, port: port);
  }
}
