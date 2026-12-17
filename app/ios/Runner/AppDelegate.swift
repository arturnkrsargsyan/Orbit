import Flutter
import UIKit
import UserNotifications
import home_widget

@main
@objc class AppDelegate: FlutterAppDelegate, FlutterImplicitEngineDelegate {
  override func application(
    _ application: UIApplication,
    didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?
  ) -> Bool {
    // Mood reminders (vault: D047): taps on them reach Dart.
    UNUserNotificationCenter.current().delegate = self as? UNUserNotificationCenterDelegate
    if #available(iOS 17, *) {
      // The mood widget's taps (vault: D044): Dart saves them in a background engine, which
      // needs the app's plugins (the database among them) registered like the main one.
      HomeWidgetBackgroundWorker.setPluginRegistrantCallback { registry in
        GeneratedPluginRegistrant.register(with: registry)
      }
      // Set before any tap is handled: iOS starts the app first when one arrives.
      LogMoodIntent.handOff = { url in
        await HomeWidgetBackgroundWorker.run(url: url, appGroup: MoodWidgetShared.appGroup)
      }
    }
    return super.application(application, didFinishLaunchingWithOptions: launchOptions)
  }

  func didInitializeImplicitFlutterEngine(_ engineBridge: FlutterImplicitEngineBridge) {
    GeneratedPluginRegistrant.register(with: engineBridge.pluginRegistry)
  }
}
