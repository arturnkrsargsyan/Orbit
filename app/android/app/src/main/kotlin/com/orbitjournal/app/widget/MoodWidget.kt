package com.orbitjournal.app.widget

import android.content.Context
import androidx.compose.runtime.Composable
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp
import androidx.glance.GlanceId
import androidx.glance.GlanceModifier
import androidx.glance.action.actionParametersOf
import androidx.glance.action.clickable
import androidx.glance.appwidget.GlanceAppWidget
import androidx.glance.appwidget.action.actionRunCallback
import androidx.glance.appwidget.cornerRadius
import androidx.glance.appwidget.provideContent
import androidx.glance.background
import androidx.glance.color.ColorProvider
import androidx.glance.currentState
import androidx.glance.layout.Alignment
import androidx.glance.layout.Box
import androidx.glance.layout.Column
import androidx.glance.layout.Row
import androidx.glance.layout.RowScope
import androidx.glance.layout.Spacer
import androidx.glance.layout.fillMaxSize
import androidx.glance.layout.fillMaxWidth
import androidx.glance.layout.height
import androidx.glance.layout.padding
import androidx.glance.semantics.contentDescription
import androidx.glance.semantics.semantics
import androidx.glance.text.FontWeight
import androidx.glance.text.Text
import androidx.glance.text.TextStyle
import com.orbitjournal.app.MainActivity
import es.antonborri.home_widget.HomeWidgetGlanceState
import es.antonborri.home_widget.HomeWidgetGlanceStateDefinition
import es.antonborri.home_widget.actionStartActivity

/**
 * Log a mood in one tap (vault: Home-screen widget, D043): two rows of numbers, 1–5 and 6–10, in
 * the mood colours, and the newest mood underneath. The header and that line open Orbit at Today.
 */
class MoodWidget : GlanceAppWidget() {

  /** home_widget's storage, which Dart writes the newest mood to. */
  override val stateDefinition = HomeWidgetGlanceStateDefinition()

  override suspend fun provideGlance(context: Context, id: GlanceId) {
    provideContent {
      val data = MoodWidgetData.from(currentState<HomeWidgetGlanceState>().preferences)
      Content(context, data, System.currentTimeMillis())
    }
  }

  /** The picker's preview (Android 15+): a mood two hours ago, as an example. */
  override suspend fun providePreview(context: Context, widgetCategory: Int) {
    val now = System.currentTimeMillis()
    provideContent {
      Content(context, MoodWidgetData(score = 7, at = now - PREVIEW_AGO, tappedAt = null), now)
    }
  }

  @Composable
  private fun Content(context: Context, data: MoodWidgetData, now: Long) {
    val openOrbit = actionStartActivity<MainActivity>(context)
    val justLogged = MoodWidgetLabels.justLogged(data, now)
    Column(
        modifier =
            GlanceModifier.fillMaxSize()
                .background(day(MoodPalette.surfaceLight, MoodPalette.surfaceDark))
                .cornerRadius(CORNER.dp)
                .padding(PADDING.dp),
    ) {
      Text(
          MoodWidgetLabels.TITLE,
          modifier = GlanceModifier.fillMaxWidth().clickable(openOrbit),
          style =
              TextStyle(
                  color = day(MoodPalette.textPrimaryLight, MoodPalette.textPrimaryDark),
                  fontSize = TITLE_SIZE.sp,
                  fontWeight = FontWeight.Medium,
              ),
      )
      Spacer(GlanceModifier.height(GAP.dp))
      for (row in ROWS) {
        Row(modifier = GlanceModifier.fillMaxWidth().defaultWeight()) {
          for (score in row) {
            ScoreButton(score, highlighted = justLogged && score == data.score)
          }
        }
      }
      Spacer(GlanceModifier.height(GAP.dp))
      Text(
          MoodWidgetLabels.line(data, now),
          maxLines = 1,
          modifier = GlanceModifier.fillMaxWidth().clickable(openOrbit),
          style =
              TextStyle(
                  color = day(MoodPalette.textSecondaryLight, MoodPalette.textSecondaryDark),
                  fontSize = LINE_SIZE.sp,
              ),
      )
    }
  }

  @Composable
  private fun RowScope.ScoreButton(score: Int, highlighted: Boolean) {
    val index = score - 1
    // The just-logged number gets a ring in the accent colour: the tap's instant answer. The
    // others' ring is the widget's own colour, so it reads as the gap between buttons.
    val ring =
        if (highlighted) day(MoodPalette.accentLight, MoodPalette.accentDark)
        else day(MoodPalette.surfaceLight, MoodPalette.surfaceDark)
    Box(
        modifier =
            GlanceModifier.defaultWeight()
                .fillMaxSize()
                .background(ring)
                .cornerRadius(BUTTON_CORNER.dp)
                .padding(RING.dp),
    ) {
      Box(
          modifier =
              GlanceModifier.fillMaxSize()
                  .background(day(MoodPalette.moodLight[index], MoodPalette.moodDark[index]))
                  .cornerRadius(BUTTON_CORNER.dp)
                  .semantics { contentDescription = "Log mood $score" }
                  .clickable(
                      actionRunCallback<LogMoodAction>(
                          actionParametersOf(LogMoodAction.SCORE to score)
                      )
                  ),
          contentAlignment = Alignment.Center,
      ) {
        Text(
            "$score",
            style =
                TextStyle(
                    color = day(MoodPalette.textOnLight[index], MoodPalette.textOnDark[index]),
                    fontSize = NUMBER_SIZE.sp,
                    fontWeight = FontWeight.Bold,
                ),
        )
      }
    }
  }

  /** Follows the phone's dark mode, as the app does with "System". */
  private fun day(light: Color, dark: Color) = ColorProvider(day = light, night = dark)

  private companion object {
    val ROWS = listOf(1..5, 6..10)

    /** Sizes in dp and sp, close to the app's: cards round at 16, spacing in steps of 4. */
    const val CORNER = 16
    const val PADDING = 12
    const val GAP = 6
    const val BUTTON_CORNER = 10

    /** The ring's width, and half the gap between buttons: visible, not heavier than a digit. */
    const val RING = 2
    const val TITLE_SIZE = 14
    const val LINE_SIZE = 12
    const val NUMBER_SIZE = 16

    /** The preview's example mood. */
    const val PREVIEW_AGO = 2 * 60 * 60 * 1000L
  }
}
