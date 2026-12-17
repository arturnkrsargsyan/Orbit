import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:home_widget/home_widget.dart';
import 'package:injectable/injectable.dart';
import 'package:orbit/application/mood_widget/widget_setup.dart';
import 'package:orbit/core/mood_widget/home_mood_widget.dart';

/// [WidgetSetup] through `home_widget` and Orbit's own channel to Kotlin
/// (`MainActivity.kt`, `Autostart.kt`).
@LazySingleton(as: WidgetSetup)
class PlatformWidgetSetup implements WidgetSetup {
  static const MethodChannel _channel = MethodChannel(
    'com.orbitjournal.app/widget_setup',
  );

  bool get _android =>
      !kIsWeb && defaultTargetPlatform == TargetPlatform.android;

  bool get _ios => !kIsWeb && defaultTargetPlatform == TargetPlatform.iOS;

  @override
  Future<bool> canPin() async =>
      _android && (await HomeWidget.isRequestPinWidgetSupported() ?? false);

  @override
  Future<void> pin() async {
    if (!_android) return;
    await HomeWidget.requestPinWidget(
      qualifiedAndroidName: HomeMoodWidget.receiver,
    );
  }

  /// iOS can't place a widget for you, so [canPin] stays false there and
  /// Orbit explains how to add it; but it can say whether it's placed.
  @override
  Future<bool> isOnHomeScreen() async {
    if (!_android && !_ios) return false;
    final placed = await HomeWidget.getInstalledWidgets();
    return placed.isNotEmpty;
  }

  @override
  Future<AutostartState> autostart() async {
    if (!_android) return AutostartState.notNeeded;
    try {
      final name = await _channel.invokeMethod<String>('autostartState');
      return AutostartState.values.asNameMap()[name] ?? AutostartState.unknown;
    } on PlatformException {
      return AutostartState.unknown;
    }
  }

  @override
  Future<bool> openAutostart() async {
    if (!_android) return false;
    try {
      return await _channel.invokeMethod<bool>('openAutostart') ?? false;
    } on PlatformException {
      return false;
    }
  }
}
