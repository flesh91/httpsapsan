package io.github.flesh91.httpsapsan

import android.content.Context
import android.content.Intent
import android.content.pm.ApplicationInfo
import android.content.pm.PackageManager
import android.content.res.Resources
import android.net.Uri
import android.os.Build
import org.xmlpull.v1.XmlPullParser
import java.security.cert.CertificateFactory
import java.security.cert.X509Certificate
import java.text.SimpleDateFormat
import java.util.Date
import java.util.Locale
import java.util.TimeZone
import java.util.concurrent.ConcurrentHashMap

/**
 * Tells whether an app accepts a certificate the user installed, from its APK alone (no root: APKs
 * are readable by every app). Android's rule: an app for Android 7 and later trusts only the
 * system's certificates unless its network security config adds the user's.
 *
 * The answer is a line for the core (`app_trust.rs`) and the interface: "yes" or "no", then
 * "+host" and "-host" for hosts with a rule of their own ("*." in front covers subdomains). "maybe"
 * for apps that check certificates in their own way, where only trying tells: Firefox, Flutter apps
 * whose config allows it, a browser whose config does not say so. "own" for a build that carries
 * the HttpSapsan certificate itself, so it needs none installed.
 */
object UserCaTrust {
    /** Per package: when it was last updated, and the answer for that version. */
    private val known = ConcurrentHashMap<String, Pair<Long, String>>()

    /** The answer for [pkg], "" when the app cannot be read. */
    fun of(context: Context, pkg: String): String = runCatching {
        val pm = context.packageManager
        val updated = pm.getPackageInfo(pkg, 0).lastUpdateTime
        known[pkg]?.takeIf { it.first == updated }?.second
            ?: read(pm, pm.getApplicationInfo(pkg, 0)).also { known[pkg] = updated to it }
    }.getOrDefault("")

    private fun read(pm: PackageManager, app: ApplicationInfo): String {
        val resources = pm.getResourcesForApplication(app)
        val id = configId(resources, app.packageName) ?: return ""
        val debuggable = app.flags and ApplicationInfo.FLAG_DEBUGGABLE != 0
        // Apps for Android 6 and earlier trust user certificates by default; preinstalled ones with
        // privileges do not.
        val old = app.targetSdkVersion < Build.VERSION_CODES.N && !app.sourceDir.orEmpty().contains("/priv-app/")
        val config = if (id == 0) NetConfig(old) else parse(resources, id, old, debuggable)
        if (config.bundled.any { isOurs(resources, app.packageName, it) }) return "own"
        val line = config.line()
        return when {
            // Dart looks at certificates itself; what the config refuses it refuses too.
            line.startsWith("yes") && AppFiles.hasLibrary(app, "libflutter.so") -> "maybe"
            // Its developer may have given Dart the certificate in code, which nothing here tells.
            debuggable && AppFiles.hasLibrary(app, "libflutter.so") -> "maybe"
            // Gecko has a store of its own.
            line != "no" && AppFiles.hasLibrary(app, "libxul.so") -> "maybe"
            line == "no" && isBrowser(pm, app.packageName) -> "maybe"
            else -> line
        }
    }

    /** The certificate the config names by [ref] ("@213...", a raw resource) is an HttpSapsan CA. */
    private fun isOurs(resources: Resources, pkg: String, ref: String): Boolean = runCatching {
        val name = ref.removePrefix("@")
        val id = name.toIntOrNull() ?: resources.getIdentifier(name, null, pkg)
        resources.openRawResource(id).use { CertificateFactory.getInstance("X.509").generateCertificates(it) }
            .any { (it as X509Certificate).subjectX500Principal.name.contains("CN=HttpSapsan CA") }
    }.getOrDefault(false)

    /** The `android:networkSecurityConfig` of the app's own manifest, 0 without one; null when the manifest was not found. */
    private fun configId(resources: Resources, pkg: String): Int? {
        // The assets hold the framework's manifest and those of the app's splits too.
        for (cookie in 1..MAX_COOKIE) {
            val found = runCatching {
                resources.assets.openXmlResourceParser(cookie, "AndroidManifest.xml").use { xml ->
                    var event = xml.next()
                    while (event != XmlPullParser.END_DOCUMENT) {
                        if (event == XmlPullParser.START_TAG) {
                            if (xml.name == "manifest" &&
                                (xml.getAttributeValue(null, "package") != pkg || xml.getAttributeValue(null, "split") != null)
                            ) {
                                return@use null
                            }
                            if (xml.name == "application") {
                                for (i in 0 until xml.attributeCount) {
                                    if (xml.getAttributeNameResource(i) == android.R.attr.networkSecurityConfig) {
                                        return@use xml.getAttributeResourceValue(i, 0)
                                    }
                                }
                                return@use 0
                            }
                        }
                        event = xml.next()
                    }
                    0
                }
            }.getOrNull()
            if (found != null) return found
        }
        return null
    }

    private fun parse(resources: Resources, id: Int, old: Boolean, debuggable: Boolean): NetConfig {
        val config = NetConfig(old)
        resources.getXml(id).use { config.read(it, debuggable) }
        // A debug build may keep its overrides in a file of their own, "<name>_debug".
        if (debuggable && config.debug == null) {
            val more = resources.getIdentifier(resources.getResourceEntryName(id) + "_debug", "xml", resources.getResourcePackageName(id))
            if (more != 0) {
                val extra = NetConfig(old)
                resources.getXml(more).use { extra.read(it, true) }
                config.debug = extra.debug
                config.bundled += extra.bundled
            }
        }
        return config
    }

    /** Opens web pages of any site, so it is a browser. */
    private fun isBrowser(pm: PackageManager, pkg: String): Boolean {
        val open = Intent(Intent.ACTION_VIEW, Uri.parse("http://any-site.invalid/"))
            .addCategory(Intent.CATEGORY_BROWSABLE)
            .setPackage(pkg)
        return pm.queryIntentActivities(open, PackageManager.MATCH_ALL).isNotEmpty()
    }

    private const val MAX_COOKIE = 40
}

/** A network security config, as far as user certificates go. [old]: trusts them by default. */
internal class NetConfig(private val old: Boolean) {
    /** Trust anchors: user certificates among them, and whether those get past pins. */
    class Anchors(var user: Boolean = false, var overridesPins: Boolean = false)

    private class Rules(val parent: Rules?) {
        var anchors: Anchors? = null
        var pins: Boolean? = null
        val domains = mutableListOf<Pair<String, Boolean>>()

        fun anchors(): Anchors? = anchors ?: parent?.anchors()
        fun pins(): Boolean = pins ?: parent?.pins() ?: false
    }

    private val base = Rules(null)
    private val rules = mutableListOf<Rules>()

    /** The debug build's extra anchors, on top of every rule; null without them. */
    var debug: Anchors? = null

    /** Certificates the app brings with it, as the config names them. */
    val bundled = mutableListOf<String>()

    fun read(xml: XmlPullParser, debuggable: Boolean) {
        val open = ArrayDeque<Rules>()
        var anchors: Anchors? = null
        var inDebug = false
        var pinsHold = false
        var event = xml.next()
        while (event != XmlPullParser.END_DOCUMENT) {
            if (event == XmlPullParser.START_TAG) {
                when (xml.name) {
                    "base-config" -> open.addLast(base)
                    "domain-config" -> open.addLast(Rules(open.lastOrNull() ?: base).also { rules += it })
                    "debug-overrides" -> inDebug = true
                    "trust-anchors" -> {
                        anchors = Anchors()
                        if (!inDebug) open.lastOrNull()?.anchors = anchors else if (debuggable) debug = anchors
                    }
                    "certificates" -> when (val src = xml.getAttributeValue(null, "src")) {
                        "user" -> {
                            anchors?.user = true
                            // Debug anchors get past pins unless told otherwise, others only when told.
                            if (flag(xml, "overridePins", inDebug)) anchors?.overridesPins = true
                        }
                        "system", null -> Unit
                        else -> if (!inDebug || debuggable) bundled += src
                    }
                    // A set of its own replaces the one above; empty, it checks nothing.
                    "pin-set" -> {
                        pinsHold = !expired(xml.getAttributeValue(null, "expiration"))
                        open.lastOrNull()?.pins = false
                    }
                    "pin" -> if (pinsHold) open.lastOrNull()?.pins = true
                    "domain" -> {
                        val subdomains = flag(xml, "includeSubdomains", false)
                        val name = xml.nextText().trim().lowercase(Locale.ROOT)
                        if (name.isNotEmpty() && name.none { it.isWhitespace() }) open.lastOrNull()?.domains?.add(name to subdomains)
                    }
                }
            } else if (event == XmlPullParser.END_TAG) {
                when (xml.name) {
                    "base-config", "domain-config" -> open.removeLastOrNull()
                    "debug-overrides" -> inDebug = false
                    "trust-anchors" -> anchors = null
                }
            }
            event = xml.next()
        }
    }

    private fun trusts(r: Rules): Boolean {
        val own = r.anchors() ?: Anchors(user = old)
        val extra = debug
        val overrides = (own.user && own.overridesPins) || (extra != null && extra.user && extra.overridesPins)
        return (own.user || extra?.user == true) && (!r.pins() || overrides)
    }

    fun line(): String {
        val byDefault = trusts(base)
        val words = rules.flatMap { r ->
            val trusts = trusts(r)
            r.domains.map { (name, subdomains) -> (if (trusts) "+" else "-") + (if (subdomains) "*." else "") + name to trusts }
        }
        // Rules that all agree with the base say nothing more.
        val said = if (words.all { it.second == byDefault }) emptyList() else words.map { it.first }
        return (listOf(if (byDefault) "yes" else "no") + said).joinToString(" ")
    }

    private fun flag(xml: XmlPullParser, name: String, default: Boolean): Boolean = when (xml.getAttributeValue(null, name)) {
        null -> default
        "true", "1", "-1" -> true
        else -> false
    }

    /** Pins past their date ("yyyy-MM-dd") are not checked any more. */
    private fun expired(date: String?): Boolean {
        if (date == null) return false
        val format = SimpleDateFormat("yyyy-MM-dd", Locale.ROOT).apply { timeZone = TimeZone.getTimeZone("UTC") }
        return runCatching { format.parse(date)!!.before(Date()) }.getOrDefault(false)
    }
}
