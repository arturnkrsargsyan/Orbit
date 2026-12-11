import 'package:material_ui/material_ui.dart';
import 'package:orbit/di/injectable.dart';
import 'package:orbit/presentation/app/app.dart';

/// Starts the app: binding, dependency injection, then the widget tree.
Future<void> runOrbit() async {
  WidgetsFlutterBinding.ensureInitialized();
  await configureDependencies();
  runApp(const OrbitApp());
}
