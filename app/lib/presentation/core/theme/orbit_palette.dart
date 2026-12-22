import 'package:material_ui/material_ui.dart';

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

/// A complete palette: light and dark colours, the 1–10 mood scale and the
/// colours of people's groups.
@immutable
class OrbitPalette {
  const OrbitPalette({
    required this.light,
    required this.dark,
    required this.moodScale,
    required this.moodScaleDark,
    required this.groupTones,
    required this.groupTonesDark,
  });

  final OrbitSchemeColors light;
  final OrbitSchemeColors dark;

  /// Exactly 10 mood colours for light mode (checked by a test); index 0 is
  /// score 1 (worst), index 9 is score 10 (best).
  final List<Color> moodScale;

  /// The same 10 for dark mode, tuned by hand: worked out from the light
  /// ones they came out washed out on charcoal.
  final List<Color> moodScaleDark;

  /// Colours for people's groups on the map in light mode. The moods take
  /// most of the colour wheel, so these are the few left that never read
  /// as a mood or as the accent (checked by a test).
  final List<Color> groupTones;

  /// The same for dark mode.
  final List<Color> groupTonesDark;

  OrbitSchemeColors scheme(Brightness brightness) =>
      brightness == Brightness.light ? light : dark;

  /// The mood scale for [brightness].
  List<Color> moodScaleFor(Brightness brightness) =>
      brightness == Brightness.light ? moodScale : moodScaleDark;

  /// The group colours for [brightness].
  List<Color> groupTonesFor(Brightness brightness) =>
      brightness == Brightness.light ? groupTones : groupTonesDark;
}
