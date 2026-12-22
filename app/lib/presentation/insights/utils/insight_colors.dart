import 'package:material_ui/material_ui.dart';
import 'package:orbit/presentation/core/theme/theme.dart';
import 'package:orbit_core/orbit_core.dart';

/// Colours with a meaning on the Insights tabs, all taken from the mood
/// scale so yellow and blue always say "better" and "worse" (vault: D053
/// Sunrise mood scale). For dots, bars and icons only: numbers and words
/// beside them keep the normal text colours, which are easier to read.
abstract final class InsightColors {
  /// The mood score whose colour says "better" and "worse".
  static const int _good = 8;
  static const int _bad = 3;

  /// "Often" for a mistake starts at mood 6's colour (1 time), each time
  /// more a step down the scale.
  static const int _firstTimeScore = 6;

  static Color good(OrbitColors colors) => colors.mood(_good);
  static Color bad(OrbitColors colors) => colors.mood(_bad);

  /// The colour of a value on the 1–10 scale.
  static Color score(OrbitColors colors, double value) =>
      colors.mood(value.round().clamp(Score.min, Score.max));

  /// Further down the scale the more often a mistake was noted.
  static Color often(OrbitColors colors, int times) => colors.mood(
    (_firstTimeScore + 1 - times).clamp(Score.min, _firstTimeScore),
  );

  /// A soft wash of [color] behind text that stays readable on it.
  static Color wash(Color color) => color.withValues(alpha: _washOpacity);

  static const double _washOpacity = 0.18;
}
