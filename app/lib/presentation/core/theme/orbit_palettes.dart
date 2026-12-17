import 'package:material_ui/material_ui.dart';
import 'package:orbit/presentation/core/theme/orbit_palette.dart';

/// Orbit's palette (vault: D045 Terracotta palette).
abstract final class OrbitPalettes {
  /// Clay accent on warm charcoal (dark, the main look) or cream (light)
  /// (vault: D045 Terracotta palette). Moods run from blue (low) through
  /// cream to amber (high): the clay accent is redder than any mood, so it
  /// never reads as a bad day or a score.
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
      Color(0xFF3F5A9C),
      Color(0xFF5674B0),
      Color(0xFF7591C4),
      Color(0xFF9CB2D8),
      Color(0xFFE3D2A6),
      Color(0xFFEBC584),
      Color(0xFFEEB56A),
      Color(0xFFEBA457),
      Color(0xFFE59248),
      Color(0xFFD9803A),
    ],
    moodScaleDark: [
      Color(0xFF5370B2),
      Color(0xFF6F8AC6),
      Color(0xFF8CA5D4),
      Color(0xFFAFC3E3),
      Color(0xFFEADBB2),
      Color(0xFFF0CD8E),
      Color(0xFFF3BE74),
      Color(0xFFF2AD62),
      Color(0xFFEE9B52),
      Color(0xFFE88A44),
    ],
  );
}
