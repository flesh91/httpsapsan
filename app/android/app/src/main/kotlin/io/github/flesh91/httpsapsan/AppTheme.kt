package io.github.flesh91.httpsapsan

import android.app.Activity
import android.app.UiModeManager
import android.content.Context
import android.os.Build

/**
 * The theme picked in the app's settings (ThemeChoice in lib/theme.dart), for what Android draws
 * before Flutter's first frame: the start window and the window under the app.
 */
object AppTheme {
    private const val PREFS = "netsieve"

    fun set(activity: Activity, theme: String) {
        val prefs = activity.getSharedPreferences(PREFS, Context.MODE_PRIVATE)
        if (prefs.getString("theme", "system") == theme) return
        prefs.edit().putString("theme", theme).apply()
        // Kept by Android for the next start. Before 12 the start window follows the phone's theme.
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) {
            activity.getSystemService(UiModeManager::class.java).setApplicationNightMode(
                when (theme) {
                    "light" -> UiModeManager.MODE_NIGHT_NO
                    "dark", "warm", "dracula" -> UiModeManager.MODE_NIGHT_YES
                    else -> UiModeManager.MODE_NIGHT_AUTO // as the phone
                },
            )
            activity.splashScreen.setSplashScreenTheme(
                when (theme) {
                    "warm" -> R.style.WarmLaunchTheme
                    "dracula" -> R.style.DraculaLaunchTheme
                    else -> 0
                },
            )
        }
        paintWindow(activity)
    }

    /** The other themes have the window's colour from the resources. */
    fun paintWindow(activity: Activity) {
        val theme = activity.getSharedPreferences(PREFS, Context.MODE_PRIVATE).getString("theme", "system")
        activity.window.setBackgroundDrawableResource(
            when (theme) {
                "warm" -> R.color.window_warm
                "dracula" -> R.color.window_dracula
                else -> R.color.window
            },
        )
    }
}
