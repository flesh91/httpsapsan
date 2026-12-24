package io.github.flesh91.httpsapsan

import android.app.KeyguardManager
import android.app.LocaleManager
import android.content.ActivityNotFoundException
import android.content.Context
import android.content.Intent
import android.content.res.Configuration
import android.content.res.Resources
import android.os.Build
import android.provider.Settings

/**
 * How the user installs the CA by hand on this phone. The way through Settings differs by maker and
 * Android version, so its names are read from the phone's own Settings app, in the phone's language.
 */
object CaGuide {
    private const val SETTINGS = "com.android.settings"

    /**
     * "secure": the phone has a screen lock; "direct": the system installer takes the certificate at
     * once (before Android 11); "steps": what to press in Settings, in order, empty when not known.
     */
    fun of(context: Context): Map<String, Any> = mapOf(
        "secure" to (context.getSystemService(KeyguardManager::class.java)?.isDeviceSecure ?: true),
        "direct" to (Build.VERSION.SDK_INT < Build.VERSION_CODES.R),
        "steps" to runCatching { steps(context) }.getOrDefault(emptyList()),
    )

    private fun steps(context: Context): List<String> {
        // Not in the app's language, which may differ from the one Settings shows. A language picked
        // for the app in Settings (Android 13+) changes the system resources of its process too.
        val locales = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
            context.getSystemService(LocaleManager::class.java).systemLocales
        } else {
            Resources.getSystem().configuration.locales
        }
        val config = Configuration(context.resources.configuration).apply { setLocales(locales) }
        val res = context.createPackageContext(SETTINGS, 0).createConfigurationContext(config).resources
        fun label(vararg names: String): String? = names.firstNotNullOfOrNull { name ->
            val id = res.getIdentifier(name, "string", SETTINGS)
            if (id == 0) null else runCatching { res.getString(id) }.getOrNull()?.trim()?.takeIf { it.isNotEmpty() }
        }
        val end = listOf(label("credentials_install"), label("ca_certificate"), label("certificate_warning_install_anyway"))
        val start = when (Build.MANUFACTURER.lowercase()) {
            "samsung" -> listOf(label("security_and_privacy_title"), label("other_security_settings"))
            "google", "nothing" -> when (Build.VERSION.SDK_INT) {
                Build.VERSION_CODES.R -> listOf(label("security_settings_title"), label("encryption_and_credential_settings_title"))
                // Android 12: Pixels have a level more in between.
                Build.VERSION_CODES.S, Build.VERSION_CODES.S_V2 -> listOf(null)
                else -> listOf(label("safety_center_title"), label("more_security_privacy_settings"), label("encryption_and_credential_settings_title"))
            }
            // Others move these around.
            else -> listOf(null)
        }
        // A way with a hole in it would mislead: then the general text is shown.
        return if ((start + end).any { it == null }) emptyList() else (start + end).filterNotNull()
    }

    /** The user's own certificates in Settings, where an old one can be removed. */
    fun openUserCertificates(context: Context) {
        try {
            context.startActivity(Intent("com.android.settings.TRUSTED_CREDENTIALS_USER").addFlags(Intent.FLAG_ACTIVITY_NEW_TASK))
        } catch (e: ActivityNotFoundException) {
            context.startActivity(Intent(Settings.ACTION_SECURITY_SETTINGS).addFlags(Intent.FLAG_ACTIVITY_NEW_TASK))
        }
    }
}
