package io.github.flesh91.httpsapsan

import android.app.Notification
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.content.Context
import android.content.Intent
import android.content.pm.ServiceInfo
import android.net.VpnService
import android.os.Build
import android.os.Handler
import android.os.Looper
import android.util.Log

/**
 * Routes all IPv4 and IPv6 traffic of the chosen apps into a TUN interface whose descriptor is
 * handed to the Rust core. HttpSapsan itself is never routed, so the core's own sockets go straight
 * to the network.
 */
class CaptureVpnService : VpnService() {

    data class Config(
        val allowed: List<String>,
        val disallowed: List<String>,
        val mtu: Int,
        /** Route IPv6 only when the real network has it; otherwise apps would get connections
         *  that fail after the handshake instead of falling back to IPv4 at once. */
        val ipv6: Boolean,
    )

    companion object {
        const val ACTION_START = "io.github.flesh91.httpsapsan.START"
        const val ACTION_STOP = "io.github.flesh91.httpsapsan.STOP"

        /** From the notification: ends the filming of the screen, too. The app does that by itself. */
        private const val ACTION_STOP_ALL = "io.github.flesh91.httpsapsan.STOP_ALL"
        const val VPN_ADDRESS_V4 = "10.111.0.2"
        const val VPN_ADDRESS_V6 = "fd6e:7365::2"
        const val FAKE_DNS = "10.111.0.53"
        private const val CHANNEL = "capture"
        const val NOTIFICATION_ID = 1

        @Volatile
        var pendingConfig: Config? = null

        /** None of the chosen apps is on the phone any more: nothing was started. */
        const val NO_APPS = -2

        /** Receives the detached TUN descriptor, -1 on failure or [NO_APPS]. */
        @Volatile
        var onEstablished: ((Int) -> Unit)? = null

        @Volatile
        var running = false
            private set

        /** Tells Flutter that capture stopped outside the app UI. */
        @Volatile
        var onStopped: (() -> Unit)? = null

        @Volatile
        private var current: CaptureVpnService? = null

        /**
         * One for the capture and the filming of the screen ([ScreenFilmService]). Android makes a
         * single row of two, and shows no button in it while the whole screen is filmed.
         */
        fun notification(context: Context, filming: Boolean): Notification {
            context.getSystemService(NotificationManager::class.java).createNotificationChannel(
                NotificationChannel(CHANNEL, Texts.channel(context), NotificationManager.IMPORTANCE_LOW),
            )
            val stop = PendingIntent.getService(
                context, 1, Intent(context, CaptureVpnService::class.java).setAction(ACTION_STOP_ALL),
                PendingIntent.FLAG_IMMUTABLE,
            )
            return Notification.Builder(context, CHANNEL)
                .setSmallIcon(android.R.drawable.ic_menu_view)
                .setContentTitle(Texts.capturing(context))
                .setContentText(if (filming) Texts.filming(context) else Texts.capturingHint(context))
                .setContentIntent(openAppIntent(context))
                .setOngoing(true)
                .addAction(Notification.Action.Builder(null, Texts.stop(context), stop).build())
                .build()
        }

        private fun openAppIntent(context: Context): PendingIntent = PendingIntent.getActivity(
            context, 0, Intent(context, MainActivity::class.java), PendingIntent.FLAG_IMMUTABLE,
        )

        /** The filming ended: the notification is of the capture alone again, if that goes on. */
        fun filmEnded() {
            Handler(Looper.getMainLooper()).post { if (running) current?.startInForeground() }
        }
    }

    override fun onCreate() {
        super.onCreate()
        current = this
        NativeBridge.init(this)
    }

    override fun onStartCommand(intent: Intent?, flags: Int, startId: Int): Int {
        when (intent?.action) {
            ACTION_STOP -> {
                shutdown()
                return START_NOT_STICKY
            }
            ACTION_STOP_ALL -> {
                stopAll()
                return START_NOT_STICKY
            }
            ACTION_START -> establish()
        }
        return START_NOT_STICKY
    }

    private fun establish() {
        val config = pendingConfig ?: Config(emptyList(), emptyList(), 1500, false)
        startInForeground()
        // Only these apps, those still installed. With none added the VPN would take the whole
        // phone, which the user did not ask for: then it does not start. HttpSapsan is excluded by
        // not being listed.
        val allowed = config.allowed.filter { it != packageName && installed(it) }
        if (config.allowed.isNotEmpty() && allowed.isEmpty()) return failed(NO_APPS)
        val builder = Builder()
            .setSession("HttpSapsan")
            .setMtu(config.mtu)
            .addAddress(VPN_ADDRESS_V4, 32)
            .addRoute("0.0.0.0", 0)
            .addDnsServer(FAKE_DNS)
            .setConfigureIntent(openAppIntent(this))
        if (config.ipv6) builder.addAddress(VPN_ADDRESS_V6, 128).addRoute("::", 0)
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) builder.setMetered(false)
        if (allowed.isNotEmpty()) {
            // One may be removed at this very moment: the others stay.
            val added = allowed.count { runCatching { builder.addAllowedApplication(it) }.isSuccess }
            if (added == 0) return failed(NO_APPS)
        } else {
            runCatching { builder.addDisallowedApplication(packageName) }
                .onFailure { Log.w("HttpSapsan", "app filter", it) }
            config.disallowed.forEach { runCatching { builder.addDisallowedApplication(it) } }
        }
        val pfd = try {
            builder.establish()
        } catch (e: Exception) {
            Log.e("HttpSapsan", "establish", e)
            null
        }
        if (pfd == null) return failed(-1)
        running = true
        // The core owns the descriptor from here and closes it when capture stops.
        val fd = pfd.detachFd()
        onEstablished?.invoke(fd)
        onEstablished = null
    }

    private fun failed(code: Int) {
        onEstablished?.invoke(code)
        onEstablished = null
        shutdown()
    }

    private fun installed(pkg: String): Boolean = runCatching { packageManager.getApplicationInfo(pkg, 0) }.isSuccess

    private fun shutdown() {
        if (running) {
            running = false
            runCatching { NativeBridge.stopCapture() }
            onStopped?.invoke()
        }
        stopForeground(STOP_FOREGROUND_REMOVE)
        stopSelf()
    }

    /** Not asked for by the app, whose interface may be gone: the filming must not outlive the capture. */
    private fun stopAll() {
        shutdown()
        ScreenFilmService.stop(this)
    }

    override fun onRevoke() = stopAll()

    override fun onDestroy() {
        if (running) {
            running = false
            runCatching { NativeBridge.stopCapture() }
            onStopped?.invoke()
            ScreenFilmService.stop(this)
        }
        current = null
        super.onDestroy()
    }

    private fun startInForeground() {
        val notification = notification(this, ScreenFilmService.running)
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.UPSIDE_DOWN_CAKE) {
            startForeground(NOTIFICATION_ID, notification, ServiceInfo.FOREGROUND_SERVICE_TYPE_SPECIAL_USE)
        } else {
            startForeground(NOTIFICATION_ID, notification)
        }
    }
}

fun Context.startCapture(config: CaptureVpnService.Config, onFd: (Int) -> Unit) {
    CaptureVpnService.pendingConfig = config
    CaptureVpnService.onEstablished = onFd
    val intent = Intent(this, CaptureVpnService::class.java).setAction(CaptureVpnService.ACTION_START)
    if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) startForegroundService(intent) else startService(intent)
}

fun Context.stopCaptureService() {
    startService(Intent(this, CaptureVpnService::class.java).setAction(CaptureVpnService.ACTION_STOP))
}
