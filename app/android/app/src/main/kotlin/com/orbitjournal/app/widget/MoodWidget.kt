package com.orbitjournal.app.widget

import android.content.Context
import androidx.compose.runtime.Composable
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.unit.Dp
import androidx.compose.ui.unit.DpSize
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp
import androidx.glance.GlanceId
import androidx.glance.GlanceModifier
import androidx.glance.LocalSize
import androidx.glance.action.actionParametersOf
import androidx.glance.action.clickable
import androidx.glance.appwidget.GlanceAppWidget
import androidx.glance.appwidget.SizeMode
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
import androidx.glance.layout.fillMaxHeight
import androidx.glance.layout.fillMaxSize
import androidx.glance.layout.fillMaxWidth
import androidx.glance.layout.padding
import androidx.glance.layout.size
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

  /** Drawn for the size it really has, so the circles can fill it. */
  override val sizeMode = SizeMode.Exact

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
    val diameter = circleDiameter(LocalSize.current)
    Column(
        modifier =
            GlanceModifier.fillMaxSize()
                .background(day(MoodPalette.surfaceLight, MoodPalette.surfaceDark))
                .cornerRadius(CORNER.dp)
                .padding(PADDING.dp),
    ) {
      Text(
          MoodWidgetLabels.TITLE,
          maxLines = 1,
          modifier = GlanceModifier.fillMaxWidth().clickable(openOrbit),
          style =
              TextStyle(
                  color = day(MoodPalette.textPrimaryLight, MoodPalette.textPrimaryDark),
                  fontSize = TITLE_SIZE.sp,
                  fontWeight = FontWeight.Medium,
              ),
      )
      for (row in ROWS) {
        Row(
            modifier = GlanceModifier.fillMaxWidth().defaultWeight(),
            verticalAlignment = Alignment.CenterVertically,
        ) {
          for (score in row) {
            ScoreCircle(score, diameter, highlighted = justLogged && score == data.score)
          }
        }
      }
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

  /**
   * One number: a circle in its mood colour, as in the app's score picker. The whole slot takes
   * the tap, not just the circle. The just-logged number sits in an accent ring.
   */
  @Composable
  private fun RowScope.ScoreCircle(score: Int, diameter: Dp, highlighted: Boolean) {
    val index = score - 1
    val log = actionRunCallback<LogMoodAction>(actionParametersOf(LogMoodAction.SCORE to score))
    Box(
        modifier =
            GlanceModifier.defaultWeight()
                .fillMaxHeight()
                .clickable(log)
                .semantics { contentDescription = "Log mood $score" },
        contentAlignment = Alignment.Center,
    ) {
      val ringed = diameter + (RING * 2).dp
      Box(
          modifier =
              GlanceModifier.size(ringed)
                  .cornerRadius(ringed / 2)
                  .background(
                      if (highlighted) day(MoodPalette.accentLight, MoodPalette.accentDark)
                      else day(MoodPalette.surfaceLight, MoodPalette.surfaceDark)
                  ),
          contentAlignment = Alignment.Center,
      ) {
        Box(
            modifier =
                GlanceModifier.size(diameter)
                    .cornerRadius(diameter / 2)
                    .background(day(MoodPalette.moodLight[index], MoodPalette.moodDark[index])),
            contentAlignment = Alignment.Center,
        ) {
          Text(
              "$score",
              style =
                  TextStyle(
                      color = day(MoodPalette.textOnLight[index], MoodPalette.textOnDark[index]),
                      fontSize = (diameter.value * NUMBER_SHARE).sp,
                      fontWeight = FontWeight.Bold,
                  ),
          )
        }
      }
    }
  }

  /**
   * The largest circle that fits a slot, whatever size the widget was stretched to: a fifth of
   * the width, half of what's left of the height after the two lines, less the ring and a gap.
   */
  private fun circleDiameter(size: DpSize): Dp {
    val slotWidth = (size.width.value - 2 * PADDING) / ROW_LENGTH
    val rowHeight = (size.height.value - 2 * PADDING - TEXT_ROWS_HEIGHT) / ROWS.size
    val fits = minOf(slotWidth, rowHeight) - 2 * RING - CIRCLE_GAP
    return fits.coerceIn(MIN_CIRCLE, MAX_CIRCLE).dp
  }

  /** Follows the phone's dark mode, as the app does with "System". */
  private fun day(light: Color, dark: Color) = ColorProvider(day = light, night = dark)

  private companion object {
    val ROWS = listOf(1..5, 6..10)
    const val ROW_LENGTH = 5

    /** Sizes in dp and sp, close to the app's: cards round at 16, spacing in steps of 4. */
    const val CORNER = 16
    const val PADDING = 12
    const val TITLE_SIZE = 14
    const val LINE_SIZE = 12

    /** Room the title and the line take, so the circles get the rest. */
    const val TEXT_ROWS_HEIGHT = 40f

    /** The ring's width: visible at a glance, not heavier than a digit. */
    const val RING = 2

    /** Space between neighbouring circles. */
    const val CIRCLE_GAP = 6f

    /** Never too small to hit, never so big it looks like a toy. */
    const val MIN_CIRCLE = 28f
    const val MAX_CIRCLE = 56f

    /** The digit's size against the circle's. */
    const val NUMBER_SHARE = 0.42f

    /** The preview's example mood. */
    const val PREVIEW_AGO = 2 * 60 * 60 * 1000L
  }
}
