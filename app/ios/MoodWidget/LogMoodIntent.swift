import AppIntents
import Foundation
import WidgetKit

/// What the widget, the tap intent and Dart share (vault: D044). Dart's side is
/// `lib/core/mood_widget/home_mood_widget.dart`; the names must match it and the Xcode project.
///
/// This file is compiled into both targets, the app and the widget, so it holds only what both
/// need: nothing in it may use Flutter.
enum MoodWidgetShared {
  /// The App Group both targets belong to, where `home_widget` keeps its storage.
  static let appGroup = "group.com.orbitjournal.app"

  /// The widget's kind: Dart reloads it by this name after a save.
  static let kind = "MoodWidget"

  /// The newest mood's score, 1–10, and when it happened (UTC milliseconds). Written by Dart.
  static let scoreKey = "mood_last_score"
  static let atKey = "mood_last_at"

  /// When a number was last tapped here, so that tap can be marked as just logged. Swift's own.
  static let tappedAtKey = "mood_tapped_at"

  static var storage: UserDefaults? { UserDefaults(suiteName: appGroup) }
}

/// A number was tapped (vault: D044). The widget answers at once; then, in the app's process,
/// Dart saves the mood through the normal repository and puts what was stored back on the widget.
@available(iOS 17, *)
struct LogMoodIntent: AppIntent {
  static var title: LocalizedStringResource = "Log mood"

  /// A button's action, not something to offer in Shortcuts or Siri.
  static var isDiscoverable = false

  @Parameter(title: "Score")
  var score: Int

  init() {}

  init(score: Int) {
    self.score = score
  }

  /// Hands a tap to Dart. Set by the app at launch (`AppDelegate.swift`); always nil in the
  /// widget, which links no Flutter. Written once at launch, before any tap, hence unsafe.
  nonisolated(unsafe) static var handOff: (@Sendable (URL) async -> Void)?

  func perform() async throws -> some IntentResult {
    let now = Int64(Date().timeIntervalSince1970 * 1000)
    if let storage = MoodWidgetShared.storage {
      storage.set(score, forKey: MoodWidgetShared.scoreKey)
      storage.set(now, forKey: MoodWidgetShared.atKey)
      storage.set(now, forKey: MoodWidgetShared.tappedAtKey)
    }
    WidgetCenter.shared.reloadTimelines(ofKind: MoodWidgetShared.kind)
    // The URL Dart reads (`mood_widget_tap.dart`). The tap time travels with it, so the mood is
    // logged for when it was tapped, however long the app takes to start.
    if let url = URL(string: "orbit://mood?score=\(score)&at=\(now)") {
      await LogMoodIntent.handOff?(url)
    }
    return .result()
  }
}

/// Makes iOS run the intent in the app's process, starting it in the background if needed, where
/// Dart and the database are (as `home_widget`'s example does). Only the app has this: in the
/// widget the intent would run in the widget's process, with no Dart.
@available(iOS 17, *)
@available(iOSApplicationExtension, unavailable)
extension LogMoodIntent: ForegroundContinuableIntent {}
