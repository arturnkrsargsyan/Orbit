import SwiftUI
import WidgetKit

/// Log a mood in one tap (vault: Home-screen widget, D044): two rows of numbers, 1–5 and 6–10, in
/// the mood colours, and the newest mood underneath. Tapping anywhere but a number opens Orbit.
struct MoodWidget: Widget {
  var body: some WidgetConfiguration {
    StaticConfiguration(kind: MoodWidgetShared.kind, provider: MoodTimeline()) { entry in
      MoodWidgetView(entry: entry)
    }
    .configurationDisplayName("Orbit")
    .description("Log how you feel in one tap")
    // The 4×2 of the design: room for two rows of five.
    .supportedFamilies([.systemMedium])
  }
}

struct MoodEntry: TimelineEntry {
  let date: Date
  let data: MoodWidgetData
}

/// When the widget redraws: now, when "just now" runs out, and every half hour so "2h ago" stays
/// near the truth, as on Android. Dart reloads it after every save.
struct MoodTimeline: TimelineProvider {
  /// How often the "ago" line is brought up to date.
  static let refresh: TimeInterval = 30 * 60

  func placeholder(in context: Context) -> MoodEntry {
    MoodEntry(date: Date(), data: .preview(now: Self.millis(Date())))
  }

  func getSnapshot(in context: Context, completion: @escaping (MoodEntry) -> Void) {
    let now = Date()
    let data = context.isPreview ? MoodWidgetData.preview(now: Self.millis(now)) : MoodWidgetData.load()
    completion(MoodEntry(date: now, data: data))
  }

  func getTimeline(in context: Context, completion: @escaping (Timeline<MoodEntry>) -> Void) {
    let now = Date()
    let data = MoodWidgetData.load()
    var entries = [MoodEntry(date: now, data: data)]
    if let at = data.at, MoodWidgetLabels.justLogged(data, now: Self.millis(now)) {
      let over = Date(timeIntervalSince1970: TimeInterval(at + MoodWidgetLabels.justLoggedMillis) / 1000)
      entries.append(MoodEntry(date: over, data: data))
    }
    completion(Timeline(entries: entries, policy: .after(now.addingTimeInterval(Self.refresh))))
  }

  static func millis(_ date: Date) -> Int64 {
    Int64(date.timeIntervalSince1970 * 1000)
  }
}

struct MoodWidgetView: View {
  let entry: MoodEntry

  @Environment(\.colorScheme) private var scheme

  private static let rows = [Array(1...5), Array(6...10)]
  private static let rowLength = 5

  /// Sizes in points, close to the app's.
  private static let titleSize: CGFloat = 14
  private static let lineSize: CGFloat = 12

  /// Room the title and the line take, so the circles get the rest.
  private static let textRowsHeight: CGFloat = 40

  /// The ring's width: visible at a glance, not heavier than a digit.
  private static let ring: CGFloat = 2

  /// Space between neighbouring circles.
  private static let circleGap: CGFloat = 6

  /// Never too small to hit, never so big it looks like a toy.
  private static let minCircle: CGFloat = 28
  private static let maxCircle: CGFloat = 56

  /// The digit's size against the circle's.
  private static let numberShare: CGFloat = 0.42

  var body: some View {
    let now = MoodTimeline.millis(entry.date)
    let justLogged = MoodWidgetLabels.justLogged(entry.data, now: now)
    GeometryReader { geometry in
      let diameter = Self.circleDiameter(geometry.size)
      VStack(alignment: .leading, spacing: 0) {
        Text(MoodWidgetLabels.title)
          .font(.system(size: Self.titleSize, weight: .medium))
          .foregroundStyle(MoodPalette.pick(MoodPalette.textPrimaryLight, MoodPalette.textPrimaryDark, scheme))
          .lineLimit(1)
        ForEach(Self.rows, id: \.self) { row in
          HStack(spacing: 0) {
            ForEach(row, id: \.self) { score in
              scoreButton(score, diameter: diameter, highlighted: justLogged && score == entry.data.score)
            }
          }
          .frame(maxHeight: .infinity)
        }
        Text(MoodWidgetLabels.line(entry.data, now: now))
          .font(.system(size: Self.lineSize))
          .foregroundStyle(MoodPalette.pick(MoodPalette.textSecondaryLight, MoodPalette.textSecondaryDark, scheme))
          .lineLimit(1)
      }
    }
    .containerBackground(for: .widget) {
      MoodPalette.pick(MoodPalette.surfaceLight, MoodPalette.surfaceDark, scheme)
    }
  }

  /// One number: a circle in its mood colour, as in the app's score picker. The whole slot takes
  /// the tap, not just the circle. The just-logged number sits in an accent ring.
  private func scoreButton(_ score: Int, diameter: CGFloat, highlighted: Bool) -> some View {
    let index = score - 1
    return Button(intent: LogMoodIntent(score: score)) {
      ZStack {
        Circle()
          .fill(highlighted ? MoodPalette.pick(MoodPalette.accentLight, MoodPalette.accentDark, scheme) : .clear)
          .frame(width: diameter + Self.ring * 2, height: diameter + Self.ring * 2)
        Circle()
          .fill(MoodPalette.pick(MoodPalette.moodLight[index], MoodPalette.moodDark[index], scheme))
          .frame(width: diameter, height: diameter)
        Text("\(score)")
          .font(.system(size: diameter * Self.numberShare, weight: .bold))
          .foregroundStyle(MoodPalette.pick(MoodPalette.textOnLight[index], MoodPalette.textOnDark[index], scheme))
      }
      .frame(maxWidth: .infinity, maxHeight: .infinity)
      .contentShape(Rectangle())
    }
    .buttonStyle(.plain)
    .accessibilityLabel("Log mood \(score)")
  }

  /// The largest circle that fits a slot: a fifth of the width, half of what's left of the
  /// height after the two lines, less the ring and a gap.
  private static func circleDiameter(_ size: CGSize) -> CGFloat {
    let slotWidth = size.width / CGFloat(rowLength)
    let rowHeight = (size.height - textRowsHeight) / CGFloat(rows.count)
    let fits = min(slotWidth, rowHeight) - ring * 2 - circleGap
    return min(max(fits, minCircle), maxCircle)
  }
}
