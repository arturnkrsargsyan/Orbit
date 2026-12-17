import SwiftUI

/// Orbit's colours for the widget: a copy of the app's palette (`orbit_palettes.dart`), with the
/// dark mood colours and the number text worked out as the app does. Index 0 is score 1. Colours
/// are 0xAARRGGBB. `test/presentation/mood_widget/widget_palette_test.dart` fails if this drifts
/// from the app.
enum MoodPalette {
  // GENERATED-PALETTE-START
  static let moodLight: [UInt32] = [
    0xFFC45037,
    0xFFD46A43,
    0xFFDE8A4E,
    0xFFE4A85E,
    0xFFE6C27A,
    0xFFCFC98A,
    0xFFA9C08A,
    0xFF84B38C,
    0xFF5FA28F,
    0xFF367E7D,
  ]
  static let moodDark: [UInt32] = [
    0xFFC76C58,
    0xFFD28163,
    0xFFDB9C6F,
    0xFFE2B57F,
    0xFFE6CC99,
    0xFFD5D0A3,
    0xFFB7C8A1,
    0xFF99BC9F,
    0xFF76AA9B,
    0xFF469291,
  ]
  static let textOnLight: [UInt32] = [
    0xFFFFFFFF,
    0xFF1A1D21,
    0xFF1A1D21,
    0xFF1A1D21,
    0xFF1A1D21,
    0xFF1A1D21,
    0xFF1A1D21,
    0xFF1A1D21,
    0xFF1A1D21,
    0xFFFFFFFF,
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
  static let surfaceLight: UInt32 = 0xFFFFFFFF
  static let surfaceDark: UInt32 = 0xFF1C2125
  static let textPrimaryLight: UInt32 = 0xFF1E2A37
  static let textPrimaryDark: UInt32 = 0xFFECEAE6
  static let textSecondaryLight: UInt32 = 0xFF66707C
  static let textSecondaryDark: UInt32 = 0xFF9AA3AB
  static let accentLight: UInt32 = 0xFF1B7F84
  static let accentDark: UInt32 = 0xFF5BB8BB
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
