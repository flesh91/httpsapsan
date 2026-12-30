package io.github.flesh91.httpsapsan

import android.content.Context
import android.content.pm.PackageManager
import android.net.ConnectivityManager
import android.os.Build
import android.system.OsConstants
import androidx.annotation.Keep
import java.net.InetAddress
import java.net.InetSocketAddress

/** Methods the Rust core calls through JNI, and the ones Kotlin calls in the core. */
@Keep
object NativeBridge {
    private lateinit var appContext: Context
    private val connectivity by lazy { appContext.getSystemService(ConnectivityManager::class.java) }

    @Volatile
    private var loaded = false

    fun init(context: Context) {
        appContext = context.applicationContext
        if (!loaded) {
            // Loading through the JVM runs JNI_OnLoad, so the core can call back into Kotlin.
            // Dart later opens the same library and gets the same handle.
            System.loadLibrary("netsieve_core")
            loaded = true
        }
    }

    /** UID of the app that owns a TCP connection seen in the VPN, or -1. */
    @JvmStatic
    fun ownerUid(srcIp: String, srcPort: Int, dstIp: String, dstPort: Int): Int {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.Q) return -1
        return try {
            connectivity.getConnectionOwnerUid(
                OsConstants.IPPROTO_TCP,
                InetSocketAddress(InetAddress.getByName(srcIp), srcPort),
                InetSocketAddress(InetAddress.getByName(dstIp), dstPort),
            )
        } catch (e: Exception) {
            -1
        }
    }

    /** "package<TAB>label" for a UID. */
    @JvmStatic
    fun describeUid(uid: Int): String? {
        val pm = appContext.packageManager
        val packages = pm.getPackagesForUid(uid) ?: return when (uid) {
            0 -> "root\tRoot"
            1000 -> "android\tAndroid system"
            else -> null
        }
        val pkg = packages.first()
        val label = try {
            pm.getApplicationLabel(pm.getApplicationInfo(pkg, 0)).toString()
        } catch (e: PackageManager.NameNotFoundException) {
            pkg
        }
        val shown = if (packages.size > 1) "$label (+${packages.size - 1})" else label
        return "$pkg\t$shown"
    }

    /**
     * Whether [pkg] accepts a user certificate ([UserCaTrust], `app_trust.rs` reads it); "" when it
     * is not known. With root nothing is foretold: what an app accepts can change then. Nor for apps
     * that share a UID and differ: a connection does not tell which of them it is from.
     */
    @JvmStatic
    fun userCaTrust(pkg: String): String {
        if (RootFeatures.granted(appContext)) return ""
        return try {
            val pm = appContext.packageManager
            val sharing = pm.getPackagesForUid(pm.getApplicationInfo(pkg, 0).uid) ?: arrayOf(pkg)
            sharing.map { UserCaTrust.of(appContext, it) }.distinct().singleOrNull() ?: ""
        } catch (e: Exception) {
            ""
        }
    }

    /** For the report of the steps made on the desktop page, as in the app; [unused]: every question has a package. */
    @JvmStatic
    fun phone(@Suppress("UNUSED_PARAMETER") unused: String): String = StepsReport.phone()

    @JvmStatic
    fun appVersion(pkg: String): String? = try {
        appContext.packageManager.getPackageInfo(pkg, 0).versionName
    } catch (e: Exception) {
        null
    }

    /** The core is about to stop desktop server [generation] by itself ("idle": an hour unused). */
    @JvmStatic
    fun desktopStopping(generation: Long, reason: String) {
        DesktopService.coreStopping(appContext, generation, reason)
    }

    @JvmStatic
    external fun stopCapture()

    /** Stops the desktop server if it is still [generation] (any when negative). */
    @JvmStatic
    external fun stopDesktop(generation: Long): Boolean

    /** The phone's Wi-Fi for the desktop server as "IPv4 address/prefix", "" without Wi-Fi. */
    @JvmStatic
    external fun setDesktopWifi(address: String)

    /** The desktop server as "generation, usb|wifi, port, address, state" (tab-separated), "" when off. */
    @JvmStatic
    external fun desktopStatus(): String

    /**
     * The held requests as JSON, once they change from generation [since] or after [timeoutMs].
     * Blocks: HoldNotifier's thread only.
     */
    @JvmStatic
    external fun interceptWait(since: Long, timeoutMs: Long): String

    /** The held requests' notification can pop up now: it counts as someone watching. */
    @JvmStatic
    external fun interceptHeartbeat()

    /** "forward", "drop" or "edit" (time for the editor); false when it is no longer held. */
    @JvmStatic
    external fun interceptDecide(hid: Long, action: String): Boolean

    /** The screen is filmed for the steps from now on, or no more ([ScreenFilmService], `steps.rs`). */
    @JvmStatic
    external fun filming(on: Boolean)

    /** The screen looks different from [atMs] on. */
    @JvmStatic
    external fun screenChanged(atMs: Long)

    /**
     * The frames to keep, three numbers each: the step, 0 for before its requests or 1 for after
     * them, the time. None after [timeoutMs] or once the filming ended. Blocks: the film's own
     * thread only.
     */
    @JvmStatic
    external fun framesWanted(timeoutMs: Long): LongArray?

    /** The picture asked for (WebP); null: the app was not on the screen, or [secret]: it does not let it be filmed. */
    @JvmStatic
    external fun putFrame(step: Long, after: Boolean, width: Int, height: Int, picture: ByteArray?, secret: Boolean)

    @JvmStatic
    external fun exportHar(): String
}
