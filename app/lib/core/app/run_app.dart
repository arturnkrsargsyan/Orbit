import 'package:material_ui/material_ui.dart';
import 'package:orbit/di/injectable.dart';
import 'package:orbit/di/locator.dart';
import 'package:orbit/presentation/app/app.dart';

/// Starts the app: binding, dependency injection, then the widget tree.
Future<void> runOrbit() async {
  WidgetsFlutterBinding.ensureInitialized();
  await configureDependencies();
  // Load the saved theme before the first frame, so it never flashes.
  await Locator.appearanceHolderCubit.load();
  runApp(const OrbitApp());
}
