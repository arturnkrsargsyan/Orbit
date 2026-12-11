import 'package:material_ui/material_ui.dart';

/// Colour-contrast helpers (WCAG 2 formula).
abstract final class ColorContrast {
  /// Dark text used on light mood colours.
  static const Color darkText = Color(0xFF1A1D21);

  /// Light text used on dark mood colours.
  static const Color lightText = Color(0xFFFFFFFF);

  /// The minimum ratio for normal-size text (WCAG AA).
  static const double minimumForText = 4.5;

  /// Contrast ratio between two colours, from 1 (none) to 21 (black on white).
  static double ratio(Color a, Color b) {
    final la = a.computeLuminance();
    final lb = b.computeLuminance();
    final (hi, lo) = la > lb ? (la, lb) : (lb, la);
    return (hi + 0.05) / (lo + 0.05);
  }

  /// [darkText] or [lightText], whichever reads better on [background].
  static Color textOn(Color background) =>
      ratio(darkText, background) >= ratio(lightText, background)
      ? darkText
      : lightText;

  /// The best contrast any of the two text colours reaches on [background].
  static double bestTextRatio(Color background) =>
      ratio(textOn(background), background);
}
