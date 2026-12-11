import 'dart:io';

import 'package:injectable/injectable.dart';
import 'package:orbit_core/orbit_core.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

/// Opens the database file before the app starts. App support folder: private
/// to the app and excluded from cloud backup on Android (vault: D017).
@module
abstract class DatabaseModule {
  @preResolve
  @singleton
  Future<OrbitDatabase> database() async {
    final folder = await getApplicationSupportDirectory();
    return OrbitDatabase.open(File(p.join(folder.path, 'orbit.sqlite')));
  }
}
