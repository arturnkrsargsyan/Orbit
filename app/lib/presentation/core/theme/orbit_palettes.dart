import 'package:material_ui/material_ui.dart';
import 'package:orbit/presentation/core/theme/orbit_palette.dart';

/// Orbit's palette (vault: D045 Terracotta palette).
abstract final class OrbitPalettes {
  /// The amber light on the app icon's planet (vault: D051 Lit planet
  /// icon). The brand's own, not a mood: the scale can change without it.
  static const Color planetAmber = Color(0xFFF2AD62);

  /// Clay accent on warm charcoal (dark, the main look) or cream (light)
  /// (vault: D045 Terracotta palette). Moods are Sunrise: violet (low),
  /// blue, teal, green, yellow, orange (high), each easy to tell from its
  /// neighbours (vault: D053). The clay accent is redder than any mood, so
  /// it never reads as a bad day or a score.
  static const terracotta = OrbitPalette(
    light: OrbitSchemeColors(
      background: Color(0xFFF8F1E7),
      surface: Color(0xFFFFFBF6),
      surfaceMuted: Color(0xFFF0E5D6),
      border: Color(0xFFE6D8C6),
      textPrimary: Color(0xFF2E2420),
      textSecondary: Color(0xFF7A6A5F),
      accent: Color(0xFFB4532F),
      onAccent: Color(0xFFFFFFFF),
      accentSoft: Color(0xFFF4DCCF),
      error: Color(0xFFB3261E),
    ),
    dark: OrbitSchemeColors(
      background: Color(0xFF161413),
      surface: Color(0xFF1F1C1A),
      surfaceMuted: Color(0xFF292523),
      border: Color(0xFF36312E),
      textPrimary: Color(0xFFF3ECE6),
      textSecondary: Color(0xFFADA39B),
      accent: Color(0xFFEC7A5C),
      onAccent: Color(0xFF2A1208),
      accentSoft: Color(0xFF45271B),
      error: Color(0xFFF2B8B5),
    ),
    moodScale: [
      Color(0xFF7263C4),
      Color(0xFF4672CC),
      Color(0xFF2F8CC0),
      Color(0xFF2BA3A2),
      Color(0xFF45B07C),
      Color(0xFF7DBB4F),
      Color(0xFFB4BC3A),
      Color(0xFFDDB52A),
      Color(0xFFF09A1E),
      Color(0xFFEA7614),
    ],
    moodScaleDark: [
      Color(0xFF9183D6),
      Color(0xFF6488DA),
      Color(0xFF4C9FCF),
      Color(0xFF46B5B4),
      Color(0xFF63C493),
      Color(0xFF9BCF74),
      Color(0xFFCBD35C),
      Color(0xFFF0CE4A),
      Color(0xFFFFB341),
      Color(0xFFFF9330),
    ],
    groupTones: [
      Color(0xFF9A55A8), // Mauve
      Color(0xFFD65C9E), // Pink
      Color(0xFFB8385A), // Rose
      Color(0xFFA48A62), // Sand
    ],
    groupTonesDark: [
      Color(0xFFC48BD0), // Mauve
      Color(0xFFEE9CCB), // Pink
      Color(0xFFE0607F), // Rose
      Color(0xFFD9C4A3), // Sand
    ],
  );
}
