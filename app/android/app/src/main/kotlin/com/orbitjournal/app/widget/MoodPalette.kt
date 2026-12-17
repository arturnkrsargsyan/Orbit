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
      )
  val moodDark =
      listOf(
          Color(0xFFC76C58),
          Color(0xFFD28163),
          Color(0xFFDB9C6F),
          Color(0xFFE2B57F),
          Color(0xFFE6CC99),
          Color(0xFFD5D0A3),
          Color(0xFFB7C8A1),
          Color(0xFF99BC9F),
          Color(0xFF76AA9B),
          Color(0xFF469291),
      )
  val textOnLight =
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
          Color(0xFFFFFFFF),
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
  val surfaceLight = Color(0xFFFFFFFF)
  val surfaceDark = Color(0xFF1C2125)
  val textPrimaryLight = Color(0xFF1E2A37)
  val textPrimaryDark = Color(0xFFECEAE6)
  val textSecondaryLight = Color(0xFF66707C)
  val textSecondaryDark = Color(0xFF9AA3AB)
  val accentLight = Color(0xFF1B7F84)
  val accentDark = Color(0xFF5BB8BB)
  // GENERATED-PALETTE-END
}
