import 'dart:developer';

import 'package:orbit/application/mood_widget/mood_widget_tap.dart';
import 'package:orbit/di/injectable.dart';
import 'package:orbit/di/locator.dart';

/// Started once per background process: two quick taps share it.
Future<void>? _ready;

/// Runs in the widget's background process when a number is tapped
/// (vault: D043). Top level, so `home_widget` can find it by handle.
@pragma('vm:entry-point')
Future<void> moodWidgetTapped(Uri? uri) async {
  final tap = MoodWidgetTap.tryParse(uri);
  if (tap == null) {
    log('Widget tap not understood: $uri');
    return;
  }
  // The same start-up as the app: one way in.
  await (_ready ??= configureDependencies());
  final saved = await Locator.widgetMoodSaver.save(tap);
  saved.match((failure) => log('Widget mood: ${failure.message}'), (_) {});
}
