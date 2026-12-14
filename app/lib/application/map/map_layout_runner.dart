import 'dart:isolate';

import 'package:injectable/injectable.dart';
import 'package:orbit_core/orbit_core.dart';

/// Lays out the map off the UI thread: with 200 people it takes tens of
/// milliseconds, enough to stutter a pan (vault: D037).
@lazySingleton
class MapLayoutRunner {
  const MapLayoutRunner();

  Future<MapLayout> run(PeopleMap map) => _inIsolate(map);

  // Static, so the closure sent to the isolate holds only [map], not this.
  static Future<MapLayout> _inIsolate(PeopleMap map) =>
      Isolate.run(() => MapLayout.of(map));
}
