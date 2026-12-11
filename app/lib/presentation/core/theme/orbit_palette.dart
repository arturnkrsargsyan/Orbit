import 'package:material_ui/material_ui.dart';
import 'package:orbit/presentation/core/theme/color_contrast.dart';

/// The colours of one brightness (light or dark) of a palette.
@immutable
class OrbitSchemeColors {
  const OrbitSchemeColors({
    required this.background,
    required this.surface,
    required this.surfaceMuted,
    required this.border,
    required this.textPrimary,
    required this.textSecondary,
    required this.accent,
    required this.onAccent,
    required this.accentSoft,
    required this.error,
  });

  /// Behind everything.
  final Color background;

  /// Cards, sheets, navigation bars.
  final Color surface;

  /// Quiet fills: inputs, chips, empty-state circles.
  final Color surfaceMuted;

  /// Hairlines and outlines.
  final Color border;

  final Color textPrimary;
  final Color textSecondary;

  /// The one quiet accent: primary buttons, selected tabs.
  final Color accent;

  /// Text and icons on [accent].
  final Color onAccent;

  /// A pale tint of [accent] for selections and highlights.
  final Color accentSoft;

  final Color error;
}

/// A complete palette: light and dark colours plus the 1–10 mood scale.
@immutable
class OrbitPalette {
  const OrbitPalette({
    required this.light,
    required this.dark,
    required this.moodScale,
  });

  final OrbitSchemeColors light;
  final OrbitSchemeColors dark;

  /// Exactly 10 mood colours for light mode (checked by a test); index 0 is score 1 (worst), index 9 is
  /// score 10 (best). Dark mode derives its own from these.
  final List<Color> moodScale;

  OrbitSchemeColors scheme(Brightness brightness) =>
      brightness == Brightness.light ? light : dark;

  /// The mood scale adjusted for [brightness]: in dark mode each colour is a
  /// little lighter and softer, so it doesn't glow on charcoal. A colour that
  /// lands where neither dark nor white text is readable keeps getting
  /// lighter until dark text is.
  List<Color> moodScaleFor(Brightness brightness) {
    if (brightness == Brightness.light) return moodScale;
    return [for (final color in moodScale) _forDark(color)];
  }

  static Color _forDark(Color color) {
    final hsl = HSLColor.fromColor(color);
    var adjusted = hsl
        .withLightness((hsl.lightness + 0.06).clamp(0.0, 1.0))
        .withSaturation((hsl.saturation * 0.88).clamp(0.0, 1.0));
    while (ColorContrast.bestTextRatio(adjusted.toColor()) <
            ColorContrast.minimumForText &&
        adjusted.lightness < 1) {
      adjusted = adjusted.withLightness(
        (adjusted.lightness + 0.01).clamp(0.0, 1.0),
      );
    }
    return adjusted.toColor();
  }
}
