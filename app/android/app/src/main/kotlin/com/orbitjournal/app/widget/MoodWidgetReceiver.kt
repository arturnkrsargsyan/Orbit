package com.orbitjournal.app.widget

import es.antonborri.home_widget.HomeWidgetGlanceWidgetReceiver

/** Named in the manifest and in Dart (`HomeMoodWidget.receiver`) to redraw the widget. */
class MoodWidgetReceiver : HomeWidgetGlanceWidgetReceiver<MoodWidget>() {
  override val glanceAppWidget = MoodWidget()
}
