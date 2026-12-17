package com.orbitjournal.app.widget

/** The widget's words, in the app's style (`sync_labels.dart`, Today). */
object MoodWidgetLabels {
  /** A tap counts as just logged this long: the widget redraws soon after the save. */
  const val JUST_LOGGED_MILLIS = 60_000L

  private const val MINUTE = 60_000L
  private const val HOUR = 60 * MINUTE
  private const val DAY = 24 * HOUR

  const val TITLE = "How are you feeling?"
  const val EMPTY = "Tap how you feel"

  /** Whether [data]'s newest mood is the one just tapped here. */
  fun justLogged(data: MoodWidgetData, now: Long): Boolean =
      data.at != null && data.at == data.tappedAt && now - data.at < JUST_LOGGED_MILLIS

  /** The line under the numbers: "Last: 7 · 2h ago", "Logged 7 · just now", or the empty hint. */
  fun line(data: MoodWidgetData, now: Long): String {
    val score = data.score ?: return EMPTY
    val at = data.at ?: return EMPTY
    if (justLogged(data, now)) return "Logged $score · just now"
    return "Last: $score · ${ago(now - at)}"
  }

  private fun ago(millis: Long): String =
      when {
        millis < MINUTE -> "just now"
        millis < HOUR -> "${millis / MINUTE} min ago"
        millis < DAY -> "${millis / HOUR}h ago"
        millis < 2 * DAY -> "yesterday"
        else -> "${millis / DAY} days ago"
      }
}
