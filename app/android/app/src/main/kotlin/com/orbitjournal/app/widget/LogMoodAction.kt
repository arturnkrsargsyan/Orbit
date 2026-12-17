package com.orbitjournal.app.widget

import android.content.Context
import android.net.Uri
import androidx.glance.GlanceId
import androidx.glance.action.ActionParameters
import androidx.glance.appwidget.action.ActionCallback
import androidx.glance.appwidget.state.updateAppWidgetState
import es.antonborri.home_widget.HomeWidgetBackgroundIntent
import es.antonborri.home_widget.HomeWidgetGlanceState
import es.antonborri.home_widget.HomeWidgetGlanceStateDefinition
import es.antonborri.home_widget.HomeWidgetPlugin

/**
 * A number was tapped (vault: D043). The widget answers at once, then Dart saves the mood in the
 * background through the normal repository and puts what was stored back on the widget.
 */
class LogMoodAction : ActionCallback {
  override suspend fun onAction(context: Context, glanceId: GlanceId, parameters: ActionParameters) {
    val score = parameters[SCORE] ?: return
    val now = System.currentTimeMillis()
    HomeWidgetPlugin.getData(context)
        .edit()
        .putInt(MoodWidgetData.SCORE_KEY, score)
        .putLong(MoodWidgetData.AT_KEY, now)
        .putLong(MoodWidgetData.TAPPED_AT_KEY, now)
        .commit()
    // Glance keeps the state it last read; ask it to read again before redrawing.
    updateAppWidgetState(context, HomeWidgetGlanceStateDefinition(), glanceId) {
      state: HomeWidgetGlanceState ->
      state
    }
    MoodWidget().update(context, glanceId)
    // The Uri Dart reads (`mood_widget_tap.dart`). The tap time travels with it, so the mood is
    // logged for when it was tapped, however long the background start takes.
    HomeWidgetBackgroundIntent.getBroadcast(
            context,
            Uri.parse("orbit://mood?score=$score&at=$now"),
        )
        .send()
  }

  companion object {
    val SCORE = ActionParameters.Key<Int>("score")
  }
}
