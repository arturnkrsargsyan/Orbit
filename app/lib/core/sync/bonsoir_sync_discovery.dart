import 'dart:async';
import 'dart:developer';
import 'dart:io';

import 'package:bonsoir/bonsoir.dart';
import 'package:injectable/injectable.dart';
import 'package:orbit/application/sync/sync_discovery.dart';
import 'package:orbit_core/orbit_core.dart';

/// [SyncDiscovery] over mDNS with bonsoir.
@LazySingleton(as: SyncDiscovery)
class BonsoirSyncDiscovery implements SyncDiscovery {
  /// The announced service carries the device ID here, so a phone can tell
  /// its PC from another Orbit on the same Wi-Fi.
  static const String _idKey = 'id';

  /// How long a phone looks by default: a PC on the same Wi-Fi answers
  /// within a second or two.
  static const Duration _defaultSearch = Duration(seconds: 4);

  BonsoirBroadcast? _broadcast;

  @override
  Future<void> announce({
    required String deviceId,
    required String name,
    required int port,
  }) async {
    await stopAnnouncing();
    final broadcast = BonsoirBroadcast(
      service: BonsoirService(
        name: name,
        type: SyncDiscovery.serviceType,
        port: port,
        attributes: {_idKey: deviceId},
      ),
    );
    try {
      await broadcast.initialize();
      await broadcast.start();
      _broadcast = broadcast;
    } on Object catch (error) {
      // The phone can still reach the PC at its last address.
      log('Announcing for sync: $error');
    }
  }

  @override
  Future<void> stopAnnouncing() async {
    await _broadcast?.stop();
    _broadcast = null;
  }

  @override
  Future<List<SyncAddress>> find(
    String deviceId, {
    Duration within = _defaultSearch,
  }) async {
    final found = <SyncAddress>{};
    final discovery = BonsoirDiscovery(type: SyncDiscovery.serviceType);
    StreamSubscription<BonsoirDiscoveryEvent>? events;
    try {
      await discovery.initialize();
      events = discovery.eventStream?.listen((event) {
        final service = event.service;
        if (service == null || service.attributes[_idKey] != deviceId) {
          return;
        }
        switch (event) {
          case BonsoirDiscoveryServiceFoundEvent():
            unawaited(service.resolve(discovery.serviceResolver));
          case BonsoirDiscoveryServiceResolvedEvent():
            // IPv4 only: the PC listens on IPv4 (vault: D041).
            for (final host in service.hostAddresses) {
              if (InternetAddress.tryParse(host)?.type ==
                  InternetAddressType.IPv4) {
                found.add(SyncAddress(host, service.port));
              }
            }
          default:
        }
      });
      await discovery.start();
      await Future<void>.delayed(within);
    } on Object catch (error) {
      log('Looking for the PC: $error');
    } finally {
      await events?.cancel();
      await discovery.stop();
    }
    return found.toList();
  }
}
