# Glance creates a widget's tap handlers by name when a tap arrives
# (actionRunCallback<LogMoodAction>), so nothing calls their constructors
# directly and R8 would strip them: a release widget's taps then fail with
# NoSuchMethodException (vault: Stage 16).
-keep class * implements androidx.glance.appwidget.action.ActionCallback {
    <init>();
}
