import SwiftUI

/// Orbit's colours for the widget: a copy of the app's palette (`orbit_palettes.dart`), with the
/// dark mood colours and the number text worked out as the app does. Index 0 is score 1. Colours
/// are 0xAARRGGBB. `test/presentation/mood_widget/widget_palette_test.dart` fails if this drifts
/// from the app.
enum MoodPalette {
  // GENERATED-PALETTE-START
  static let moodLight: [UInt32] = [
    0xFF3F5A9C,
    0xFF5674B0,
    0xFF7591C4,
    0xFF9CB2D8,
    0xFFE3D2A6,
    0xFFEBC584,
    0xFFEEB56A,
    0xFFEBA457,
    0xFFE59248,
    0xFFD9803A,
  ]
  static let moodDark: [UInt32] = [
    0xFF5370B2,
    0xFF6F8AC6,
    0xFF8CA5D4,
    0xFFAFC3E3,
    0xFFEADBB2,
    0xFFF0CD8E,
    0xFFF3BE74,
    0xFFF2AD62,
    0xFFEE9B52,
    0xFFE88A44,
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
    0xFFFFFFFF,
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
