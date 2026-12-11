import 'package:material_ui/material_ui.dart';
import 'package:orbit/presentation/core/theme/orbit_palette.dart';

/// Orbit's palette (vault: D023 Palette picked from a preview screen).
abstract final class OrbitPalettes {
  /// Teal accent from the original spec cover, warm off-white background.
  static const calmTeal = OrbitPalette(
    light: OrbitSchemeColors(
      background: Color(0xFFF7F5F0),
      surface: Color(0xFFFFFFFF),
      surfaceMuted: Color(0xFFEFEBE3),
      border: Color(0xFFE3DED4),
      textPrimary: Color(0xFF1E2A37),
      textSecondary: Color(0xFF66707C),
      accent: Color(0xFF1B7F84),
      onAccent: Color(0xFFFFFFFF),
      accentSoft: Color(0xFFD9ECEB),
      error: Color(0xFFB3261E),
    ),
    dark: OrbitSchemeColors(
      background: Color(0xFF14181B),
      surface: Color(0xFF1C2125),
      surfaceMuted: Color(0xFF252B30),
      border: Color(0xFF2F363C),
      textPrimary: Color(0xFFECEAE6),
      textSecondary: Color(0xFF9AA3AB),
      accent: Color(0xFF5BB8BB),
      onAccent: Color(0xFF0E2A2B),
      accentSoft: Color(0xFF1F3A3B),
      error: Color(0xFFF2B8B5),
    ),
    moodScale: [
      Color(0xFFC45037),
      Color(0xFFD46A43),
      Color(0xFFDE8A4E),
      Color(0xFFE4A85E),
      Color(0xFFE6C27A),
      Color(0xFFCFC98A),
      Color(0xFFA9C08A),
      Color(0xFF84B38C),
      Color(0xFF5FA28F),
      Color(0xFF367E7D),
    ],
  );
}
