import Foundation

/// The widget's words, the same as Android's (`MoodWidgetLabels.kt`).
enum MoodWidgetLabels {
  /// A tap counts as just logged this long: the widget redraws soon after the save.
  static let justLoggedMillis: Int64 = 60_000

  static let minute: Int64 = 60_000
  static let hour: Int64 = 60 * minute
  static let day: Int64 = 24 * hour

  static let title = "How are you feeling?"
  static let empty = "Tap how you feel"

  /// Whether [data]'s newest mood is the one just tapped here.
  static func justLogged(_ data: MoodWidgetData, now: Int64) -> Bool {
    guard let at = data.at else { return false }
    return at == data.tappedAt && now - at < justLoggedMillis
  }

  /// The line under the numbers: "Last: 7 · 2h ago", "Logged 7 · just now", or the empty hint.
  static func line(_ data: MoodWidgetData, now: Int64) -> String {
    guard let score = data.score, let at = data.at else { return empty }
    if justLogged(data, now: now) { return "Logged \(score) · just now" }
    return "Last: \(score) · \(ago(now - at))"
  }

  private static func ago(_ millis: Int64) -> String {
    switch millis {
    case ..<minute: return "just now"
    case ..<hour: return "\(millis / minute) min ago"
    case ..<day: return "\(millis / hour)h ago"
    case ..<(2 * day): return "yesterday"
    default: return "\(millis / day) days ago"
    }
  }
}
