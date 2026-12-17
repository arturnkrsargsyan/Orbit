import 'package:material_ui/material_ui.dart';
import 'package:orbit/di/injectable.dart';
import 'package:orbit/di/locator.dart';
import 'package:orbit/presentation/app/app.dart';

/// Starts the app: binding, dependency injection, then the widget tree.
Future<void> runOrbit() async {
  WidgetsFlutterBinding.ensureInitialized();
  await configureDependencies();
  // The home-screen widget (vault: D043): its taps reach Dart, and it
  // follows the newest mood from here on.
  await Locator.moodWidget.listenForTaps();
  Locator.moodWidgetMirror.start();
  // Mood reminders (vault: D047): planned now and whenever a mood changes.
  Locator.reminderScheduler.start();
  // Load the saved theme before the first frame, so it never flashes.
  await Locator.appearanceHolderCubit.load();
  // If it can't be read, better no welcome than one on every launch.
  final welcomeSeen = (await Locator.settings.getWelcomeSeen()).getOrElse(
    (_) => true,
  );
  runApp(OrbitApp(showWelcome: !welcomeSeen));
}
