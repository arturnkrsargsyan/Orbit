package com.orbitjournal.app.widget

import android.app.AppOpsManager
import android.content.ActivityNotFoundException
import android.content.ComponentName
import android.content.Context
import android.content.Intent
import android.net.Uri
import android.os.Build
import android.os.Process
import android.provider.Settings

/**
 * Xiaomi's Autostart switch (vault: D043). With it off, HyperOS and MIUI won't start Orbit for a
 * widget tap, so the tap is lost. There is no official way to read the switch: Xiaomi keeps it as
 * its own app-op, which [state] reads the way known libraries do, and reports as unknown if that
 * stops working.
 */
object Autostart {
  /** Xiaomi's app-op number for Autostart, as `adb shell appops get` shows it (`MIUIOP(10008)`). */
  private const val OP_AUTO_START = 10008

  private val XIAOMI_BRANDS = setOf("xiaomi", "redmi", "poco")

  /** What Dart reads (`autostart_state.dart`). */
  const val NOT_NEEDED = "notNeeded"
  const val ALLOWED = "allowed"
  const val BLOCKED = "blocked"
  const val UNKNOWN = "unknown"

  fun isNeeded(): Boolean =
      Build.MANUFACTURER.lowercase() in XIAOMI_BRANDS || Build.BRAND.lowercase() in XIAOMI_BRANDS

  fun state(context: Context): String {
    if (!isNeeded()) return NOT_NEEDED
    return try {
      val ops = context.getSystemService(Context.APP_OPS_SERVICE) as AppOpsManager
      val check =
          AppOpsManager::class
              .java
              .getMethod(
                  "checkOpNoThrow",
                  Int::class.javaPrimitiveType,
                  Int::class.javaPrimitiveType,
                  String::class.java,
              )
      val mode = check.invoke(ops, OP_AUTO_START, Process.myUid(), context.packageName) as Int
      if (mode == AppOpsManager.MODE_ALLOWED) ALLOWED else BLOCKED
    } catch (error: Exception) {
      // Hidden from apps on this system: Dart then asks the person instead.
      UNKNOWN
    }
  }

  /**
   * Opens the Autostart page; failing that, Orbit's App info, where newer systems list Autostart.
   * Returns whether anything opened.
   */
  fun open(context: Context): Boolean {
    val pages =
        listOf(
            Intent("miui.intent.action.OP_AUTO_START").addCategory(Intent.CATEGORY_DEFAULT),
            Intent()
                .setComponent(
                    ComponentName(
                        "com.miui.securitycenter",
                        "com.miui.permcenter.autostart.AutoStartManagementActivity",
                    )
                ),
            Intent(
                Settings.ACTION_APPLICATION_DETAILS_SETTINGS,
                Uri.fromParts("package", context.packageName, null),
            ),
        )
    for (page in pages) {
      try {
        context.startActivity(page.addFlags(Intent.FLAG_ACTIVITY_NEW_TASK))
        return true
      } catch (error: ActivityNotFoundException) {
        continue
      } catch (error: SecurityException) {
        continue
      }
    }
    return false
  }
}
