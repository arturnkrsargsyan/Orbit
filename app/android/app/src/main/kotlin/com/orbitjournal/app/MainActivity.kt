package com.orbitjournal.app

import com.orbitjournal.app.widget.Autostart
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
  override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
    super.configureFlutterEngine(flutterEngine)
    // The widget's setup help (vault: D043); Dart's side is `platform_widget_setup.dart`.
    MethodChannel(flutterEngine.dartExecutor.binaryMessenger, WIDGET_SETUP).setMethodCallHandler {
        call,
        result ->
      when (call.method) {
        "autostartState" -> result.success(Autostart.state(this))
        "openAutostart" -> result.success(Autostart.open(this))
        else -> result.notImplemented()
      }
    }
  }

  private companion object {
    const val WIDGET_SETUP = "com.orbitjournal.app/widget_setup"
  }
}
