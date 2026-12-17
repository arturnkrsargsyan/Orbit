package com.orbitjournal.app.widget

import android.content.SharedPreferences

/**
 * What the widget shows, kept in home_widget's storage. The keys are shared with Dart
 * (`lib/core/mood_widget/home_mood_widget.dart`), which writes the newest mood there.
 */
data class MoodWidgetData(
    /** The newest mood's score, 1–10; null with none. */
    val score: Int?,
    /** When it happened, UTC milliseconds. */
    val at: Long?,
    /** When a number was last tapped here, so that tap can be marked as just logged. */
    val tappedAt: Long?,
) {
  companion object {
    const val SCORE_KEY = "mood_last_score"
    const val AT_KEY = "mood_last_at"

    /** Kotlin's own: Dart never writes it. */
    const val TAPPED_AT_KEY = "mood_tapped_at"

    fun from(preferences: SharedPreferences): MoodWidgetData {
      val all = preferences.all
      // Dart stores small numbers as Int and large ones as Long: read either.
      fun number(key: String) = (all[key] as? Number)?.toLong()
      return MoodWidgetData(
          score = number(SCORE_KEY)?.toInt(),
          at = number(AT_KEY),
          tappedAt = number(TAPPED_AT_KEY),
      )
    }
  }
}
