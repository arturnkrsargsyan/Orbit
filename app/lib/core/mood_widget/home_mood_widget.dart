import 'package:flutter/foundation.dart';
import 'package:home_widget/home_widget.dart';
import 'package:injectable/injectable.dart';
import 'package:orbit/application/mood_widget/mood_widget.dart';
import 'package:orbit/core/mood_widget/mood_widget_callback.dart';
import 'package:orbit_core/orbit_core.dart';

/// [MoodWidget] through `home_widget`. The keys and the receiver's name are
/// shared with the Kotlin side (`MoodWidget.kt`).
@LazySingleton(as: MoodWidget)
class HomeMoodWidget implements MoodWidget {
  /// The latest mood's score, 1–10.
  static const String scoreKey = 'mood_last_score';

  /// When the latest mood happened, UTC milliseconds.
  static const String atKey = 'mood_last_at';

  static const String receiver =
      'com.orbitjournal.app.widget.MoodWidgetReceiver';

  @override
  bool get isSupported =>
      !kIsWeb && defaultTargetPlatform == TargetPlatform.android;

  @override
  Future<void> listenForTaps() async {
    if (!isSupported) return;
    await HomeWidget.registerInteractivityCallback(moodWidgetTapped);
  }

  @override
  Future<void> show(MoodEntry? latest) async {
    if (!isSupported) return;
    await HomeWidget.saveWidgetData<int>(scoreKey, latest?.score.value);
    await HomeWidget.saveWidgetData<int>(
      atKey,
      latest?.moment.utc.millisecondsSinceEpoch,
    );
    await HomeWidget.updateWidget(qualifiedAndroidName: receiver);
  }
}
