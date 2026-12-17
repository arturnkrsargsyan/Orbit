import Foundation

/// What the widget shows, read from `home_widget`'s storage in the App Group (vault: D044).
struct MoodWidgetData {
  /// The newest mood's score, 1–10; nil with none.
  let score: Int?

  /// When it happened, UTC milliseconds.
  let at: Int64?

  /// When a number was last tapped here.
  let tappedAt: Int64?

  static func load() -> MoodWidgetData {
    let storage = MoodWidgetShared.storage
    // Dart's numbers arrive as NSNumber, small or large: read either.
    func number(_ key: String) -> Int64? {
      (storage?.object(forKey: key) as? NSNumber)?.int64Value
    }
    return MoodWidgetData(
      score: number(MoodWidgetShared.scoreKey).map { Int($0) },
      at: number(MoodWidgetShared.atKey),
      tappedAt: number(MoodWidgetShared.tappedAtKey)
    )
  }

  /// The gallery's example: a 7, two hours ago.
  static func preview(now: Int64) -> MoodWidgetData {
    MoodWidgetData(score: 7, at: now - MoodWidgetLabels.hour * 2, tappedAt: nil)
  }
}
