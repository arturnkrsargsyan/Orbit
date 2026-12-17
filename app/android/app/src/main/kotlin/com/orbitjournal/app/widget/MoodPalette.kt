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
      )
  val moodDark =
      listOf(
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
          Color(0xFFFFFFFF),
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
