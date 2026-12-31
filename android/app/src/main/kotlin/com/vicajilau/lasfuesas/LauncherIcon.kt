package com.vicajilau.lasfuesas

import android.content.ComponentName
import android.content.Context
import android.content.pm.PackageManager
import android.content.res.Configuration
import android.media.AudioManager

/** The icon of the launcher, by day or by night as the theme of the phone. */
object LauncherIcon {
    /**
     * To be called on leaving the app. It does nothing while something plays:
     * disabling the alias the app was opened with can close its task, which
     * would stop the radio.
     */
    fun matchTheme(context: Context) {
        val audio = context.getSystemService(Context.AUDIO_SERVICE) as AudioManager
        if (audio.isMusicActive) return

        // Development builds have no aliases.
        if (!exists(context, "NightIcon")) return

        val isNight = context.resources.configuration.uiMode and
            Configuration.UI_MODE_NIGHT_MASK == Configuration.UI_MODE_NIGHT_YES
        // The new one first, so that there is always an icon.
        setEnabled(context, if (isNight) "NightIcon" else "DayIcon", true)
        setEnabled(context, if (isNight) "DayIcon" else "NightIcon", false)
    }

    private fun component(context: Context, alias: String) =
        ComponentName(context, "${context.packageName}.$alias")

    private fun exists(context: Context, alias: String): Boolean = try {
        context.packageManager.getActivityInfo(
            component(context, alias),
            PackageManager.MATCH_DISABLED_COMPONENTS,
        )
        true
    } catch (_: PackageManager.NameNotFoundException) {
        false
    }

    private fun setEnabled(context: Context, alias: String, enabled: Boolean) {
        val component = component(context, alias)
        val wanted = if (enabled) {
            PackageManager.COMPONENT_ENABLED_STATE_ENABLED
        } else {
            PackageManager.COMPONENT_ENABLED_STATE_DISABLED
        }
        val packages = context.packageManager
        if (packages.getComponentEnabledSetting(component) == wanted) return

        packages.setComponentEnabledSetting(component, wanted, PackageManager.DONT_KILL_APP)
    }
}
