import 'package:material_ui/material_ui.dart';

/// Text styles. One typeface for the whole app.
abstract final class OrbitTypography {
  /// Inter 4.1, bundled in `assets/fonts/inter`.
  /// Weights: 400, 400 italic, 500, 600, 700.
  static const String fontFamily = 'Inter';

  /// The type scale, without colours (the theme applies them).
  ///
  /// Who uses what, so text of one kind has one size (vault: D053):
  /// - `titleMedium` (16): titles of cards, sections and timeline entries.
  /// - `titleSmall` (14): names and values inside a card.
  /// - `bodyLarge` (16): what you wrote yourself, and form fields.
  /// - `bodyMedium` (14): Orbit's own sentences.
  /// - `bodySmall`, `labelMedium` (13): secondary lines.
  /// - `labelSmall` (12): the smallest, for charts and map names.
  static TextTheme get textTheme => const TextTheme(
    displaySmall: TextStyle(
      fontSize: 36,
      height: 44 / 36,
      fontWeight: FontWeight.w600,
      letterSpacing: -0.6,
    ),
    headlineMedium: TextStyle(
      fontSize: 28,
      height: 36 / 28,
      fontWeight: FontWeight.w600,
      letterSpacing: -0.4,
    ),
    headlineSmall: TextStyle(
      fontSize: 24,
      height: 32 / 24,
      fontWeight: FontWeight.w600,
      letterSpacing: -0.3,
    ),
    titleLarge: TextStyle(
      fontSize: 20,
      height: 28 / 20,
      fontWeight: FontWeight.w600,
      letterSpacing: -0.2,
    ),
    titleMedium: TextStyle(
      fontSize: 16,
      height: 24 / 16,
      fontWeight: FontWeight.w600,
    ),
    titleSmall: TextStyle(
      fontSize: 14,
      height: 20 / 14,
      fontWeight: FontWeight.w600,
    ),
    bodyLarge: TextStyle(
      fontSize: 16,
      height: 24 / 16,
      fontWeight: FontWeight.w400,
    ),
    bodyMedium: TextStyle(
      fontSize: 14,
      height: 20 / 14,
      fontWeight: FontWeight.w400,
    ),
    bodySmall: TextStyle(
      fontSize: 13,
      height: 18 / 13,
      fontWeight: FontWeight.w400,
    ),
    labelLarge: TextStyle(
      fontSize: 14,
      height: 20 / 14,
      fontWeight: FontWeight.w600,
    ),
    labelMedium: TextStyle(
      fontSize: 13,
      height: 18 / 13,
      fontWeight: FontWeight.w600,
    ),
    labelSmall: TextStyle(
      fontSize: 12,
      height: 16 / 12,
      fontWeight: FontWeight.w600,
      letterSpacing: 0.2,
    ),
  );
}
