import 'dart:developer';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:home_widget/home_widget.dart';
import 'package:injectable/injectable.dart';
import 'package:orbit/application/mood_widget/mood_widget.dart';
import 'package:orbit/core/mood_widget/ios_version.dart';
import 'package:orbit/core/mood_widget/mood_widget_callback.dart';
import 'package:orbit_core/orbit_core.dart';

/// [MoodWidget] through `home_widget`. The keys and names are shared with
/// the Kotlin side (`MoodWidget.kt`) and the Swift side (`MoodWidget.swift`).
@LazySingleton(as: MoodWidget)
class HomeMoodWidget implements MoodWidget {
  /// The latest mood's score, 1–10.
  static const String scoreKey = 'mood_last_score';

  /// When the latest mood happened, UTC milliseconds.
  static const String atKey = 'mood_last_at';

  static const String receiver =
      'com.orbitjournal.app.widget.MoodWidgetReceiver';

  /// The iOS widget's kind, and the App Group its storage lives in
  /// (vault: D044). Both must match the Xcode project.
  static const String iosKind = 'MoodWidget';
  static const String appGroup = 'group.com.orbitjournal.app';

  bool get _ios => !kIsWeb && defaultTargetPlatform == TargetPlatform.iOS;

  @override
  late final bool isSupported =
      !kIsWeb &&
      switch (defaultTargetPlatform) {
        TargetPlatform.android => true,
        // Read once: the iOS version can't change while Orbit runs.
        TargetPlatform.iOS =>
          (iosMajorVersion(Platform.operatingSystemVersion) ?? 0) >=
              firstInteractiveWidgetIos,
        _ => false,
      };

  /// On iOS every call needs the App Group first, in the app and in the
  /// background engine alike; once per engine is enough.
  late final Future<void> _ready = _ios
      ? HomeWidget.setAppGroupId(appGroup)
      : Future.value();

  @override
  Future<void> listenForTaps() async {
    if (!isSupported) return;
    await _ready;
    try {
      await HomeWidget.registerInteractivityCallback(moodWidgetTapped);
    } on PlatformException catch (error) {
      // An iOS version check that got it wrong: no taps, but the app runs.
      log('Widget taps unavailable: ${error.message}');
    }
  }

  @override
  Future<void> show(MoodEntry? latest) async {
    if (!isSupported) return;
    await _ready;
    await HomeWidget.saveWidgetData<int>(scoreKey, latest?.score.value);
    await HomeWidget.saveWidgetData<int>(
      atKey,
      latest?.moment.utc.millisecondsSinceEpoch,
    );
    await HomeWidget.updateWidget(
      qualifiedAndroidName: receiver,
      iOSName: iosKind,
    );
  }
}
