package com.orbitjournal.app.widget

import androidx.compose.ui.graphics.Color

/**
 * Orbit's colours for the widget: a copy of the app's palette (`orbit_palettes.dart`), with the
 * dark mood colours and the number text worked out as the app does. Index 0 is score 1.
 * `test/presentation/mood_widget/widget_palette_test.dart` fails if this drifts from the app.
 */
object MoodPalette {
  // GENERATED-PALETTE-START
  val moodLight =
      listOf(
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
      )
  val moodDark =
      listOf(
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
      )
  val textOnLight =
      listOf(
          Color(0xFFFFFFFF),
          Color(0xFFFFFFFF),
          Color(0xFF1A1D21),
          Color(0xFF1A1D21),
          Color(0xFF1A1D21),
          Color(0xFF1A1D21),
          Color(0xFF1A1D21),
          Color(0xFF1A1D21),
          Color(0xFF1A1D21),
          Color(0xFF1A1D21),
      )
  val textOnDark =
      listOf(
          Color(0xFF1A1D21),
          Color(0xFF1A1D21),
          Color(0xFF1A1D21),
          Color(0xFF1A1D21),
          Color(0xFF1A1D21),
          Color(0xFF1A1D21),
          Color(0xFF1A1D21),
          Color(0xFF1A1D21),
          Color(0xFF1A1D21),
          Color(0xFF1A1D21),
      )
  val surfaceLight = Color(0xFFFFFBF6)
  val surfaceDark = Color(0xFF1F1C1A)
  val textPrimaryLight = Color(0xFF2E2420)
  val textPrimaryDark = Color(0xFFF3ECE6)
  val textSecondaryLight = Color(0xFF7A6A5F)
  val textSecondaryDark = Color(0xFFADA39B)
  val accentLight = Color(0xFFB4532F)
  val accentDark = Color(0xFFEC7A5C)
  // GENERATED-PALETTE-END
}
