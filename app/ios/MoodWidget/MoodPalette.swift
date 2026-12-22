import SwiftUI

/// Orbit's colours for the widget: a copy of the app's palette (`orbit_palettes.dart`), with the
/// dark mood colours and the number text worked out as the app does. Index 0 is score 1. Colours
/// are 0xAARRGGBB. `test/presentation/mood_widget/widget_palette_test.dart` fails if this drifts
/// from the app.
enum MoodPalette {
  // GENERATED-PALETTE-START
  static let moodLight: [UInt32] = [
    0xFF7263C4,
    0xFF4672CC,
    0xFF2F8CC0,
    0xFF2BA3A2,
    0xFF45B07C,
    0xFF7DBB4F,
    0xFFB4BC3A,
    0xFFDDB52A,
    0xFFF09A1E,
    0xFFEA7614,
  ]
  static let moodDark: [UInt32] = [
    0xFF9183D6,
    0xFF6488DA,
    0xFF4C9FCF,
    0xFF46B5B4,
    0xFF63C493,
    0xFF9BCF74,
    0xFFCBD35C,
    0xFFF0CE4A,
    0xFFFFB341,
    0xFFFF9330,
  ]
  static let textOnLight: [UInt32] = [
    0xFFFFFFFF,
    0xFFFFFFFF,
    0xFF1A1D21,
    0xFF1A1D21,
    0xFF1A1D21,
    0xFF1A1D21,
    0xFF1A1D21,
    0xFF1A1D21,
    0xFF1A1D21,
    0xFF1A1D21,
  ]
  static let textOnDark: [UInt32] = [
    0xFF1A1D21,
    0xFF1A1D21,
    0xFF1A1D21,
    0xFF1A1D21,
    0xFF1A1D21,
    0xFF1A1D21,
    0xFF1A1D21,
    0xFF1A1D21,
    0xFF1A1D21,
    0xFF1A1D21,
  ]
  static let surfaceLight: UInt32 = 0xFFFFFBF6
  static let surfaceDark: UInt32 = 0xFF1F1C1A
  static let textPrimaryLight: UInt32 = 0xFF2E2420
  static let textPrimaryDark: UInt32 = 0xFFF3ECE6
  static let textSecondaryLight: UInt32 = 0xFF7A6A5F
  static let textSecondaryDark: UInt32 = 0xFFADA39B
  static let accentLight: UInt32 = 0xFFB4532F
  static let accentDark: UInt32 = 0xFFEC7A5C
  // GENERATED-PALETTE-END

  /// [light] or [dark], as the phone's appearance is set.
  static func pick(_ light: UInt32, _ dark: UInt32, _ scheme: ColorScheme) -> Color {
    color(scheme == .dark ? dark : light)
  }

  private static func color(_ argb: UInt32) -> Color {
    Color(
      .sRGB,
      red: Double((argb >> 16) & 0xFF) / 255,
      green: Double((argb >> 8) & 0xFF) / 255,
      blue: Double(argb & 0xFF) / 255,
      opacity: Double((argb >> 24) & 0xFF) / 255
    )
  }
}
