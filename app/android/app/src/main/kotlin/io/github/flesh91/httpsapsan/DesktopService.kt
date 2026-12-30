package io.github.flesh91.httpsapsan

import android.app.Notification
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.app.Service
import android.content.Context
import android.content.Intent
import android.content.pm.ServiceInfo
import android.net.ConnectivityManager
import android.net.LinkProperties
import android.net.Network
import android.net.NetworkCapabilities
import android.net.NetworkRequest
import android.os.Build
import android.os.Handler
import android.os.HandlerThread
import android.os.IBinder
import android.os.Looper
import java.net.Inet4Address

/**
 * Runs while the desktop mode's web server does: keeps the process alive with a quiet
 * notification that says where the server listens (never the login code: it shows on the lock
 * screen), offers to turn it off, and tells the core the phone's Wi-Fi address and subnet. In
 * Wi-Fi mode the server listens on that address only and lets in computers on that subnet only
 * (not mobile data, a hotspot, tethering or a VPN), and follows it as Wi-Fi comes, goes and
 * changes. While the port there is taken by another app, it tries again now and then.
 *
 * The app's settings file belongs to Dart. A stop that happens here (the notification's button,
 * auto-off in the core, the service going away) is written down as a marker with the server's
 * generation before the server goes; Dart takes the marker and turns the setting off, now if it
 * is running, otherwise on its next start. A marker older than the server Dart runs is stale.
 */
class DesktopService : Service() {

    companion object {
        private const val ACTION_SHOW = "io.github.flesh91.httpsapsan.DESKTOP_SHOW"
        private const val ACTION_OFF = "io.github.flesh91.httpsapsan.DESKTOP_OFF"
        /** Opens the app on the desktop mode's screen (a tap on the notification). */
        const val ACTION_OPEN = "io.github.flesh91.httpsapsan.OPEN_DESKTOP"
        private const val EXTRA_GENERATION = "generation"
        private const val CHANNEL = "desktop"
        private const val NOTIFICATION_ID = 2
        private const val PREFS = "netsieve"
        private const val KEY_OFF_GENERATION = "desktopOffGeneration"
        private const val KEY_OFF_REASON = "desktopOffReason"
        /** Listening on the Wi-Fi address failed: the first try again after this, then less often. */
        private const val RETRY_FIRST_MS = 2_000L
        private const val RETRY_MAX_MS = 60_000L

        private val main = Handler(Looper.getMainLooper())
        private val markerLock = Any()

        /** The running service; set and cleared on the main thread. */
        private var instance: DesktopService? = null

        /** Tells Flutter that the desktop mode was turned off outside the app UI. */
        @Volatile
        var onStopped: (() -> Unit)? = null

        /** Starts the service for server [generation], or points the running one at it. */
        fun start(context: Context, generation: Long) {
            val running = instance
            if (running == null) {
                // The address now, so a Wi-Fi server listens before Dart reads its state; the
                // network callback keeps it current from here.
                val cm = context.getSystemService(ConnectivityManager::class.java)
                NativeBridge.setDesktopWifi(wifiNetworks(cm).values.firstOrNull { it != null } ?: "")
            }
            val intent = Intent(context, DesktopService::class.java)
                .setAction(ACTION_SHOW)
                .putExtra(EXTRA_GENERATION, generation)
            context.startForegroundService(intent)
        }

        fun stop(context: Context) {
            context.stopService(Intent(context, DesktopService::class.java))
        }

        /**
         * Whether the notification can show in the shade: notifications are allowed (on Android
         * 13+ that takes the permission) and its channel is not turned off. Without it nothing
         * tells that the server runs, and there is no "Turn off" outside the app.
         */
        fun notificationShown(context: Context): Boolean {
            val manager = context.getSystemService(NotificationManager::class.java)
            if (!manager.areNotificationsEnabled()) return false
            return manager.getNotificationChannel(CHANNEL)?.importance != NotificationManager.IMPORTANCE_NONE
        }

        /** Posts the notification again, now that it can show: one posted while it could not never does. */
        fun repost() {
            main.post { instance?.refresh() }
        }

        /** The core is about to stop server [generation] by itself ("idle": nobody used it for an hour). */
        fun coreStopping(context: Context, generation: Long, reason: String) {
            markOff(context, generation, reason)
            main.post {
                instance?.serverGone(generation)
                onStopped?.invoke()
            }
        }

        private fun markOff(context: Context, generation: Long, reason: String) = synchronized(markerLock) {
            // Every stop is of the server running then, so the last one written is what counts.
            // commit(): on disk before the server goes, in case the process goes with it.
            context.getSharedPreferences(PREFS, Context.MODE_PRIVATE).edit()
                .putLong(KEY_OFF_GENERATION, generation)
                .putString(KEY_OFF_REASON, reason)
                .commit()
        }

        /** The stop written down outside the app UI, removed as it is read; null when there is none. */
        fun takeOff(context: Context): Map<String, Any>? = synchronized(markerLock) {
            val prefs = context.getSharedPreferences(PREFS, Context.MODE_PRIVATE)
            if (!prefs.contains(KEY_OFF_GENERATION)) return null
            val marker = mapOf<String, Any>(
                "generation" to prefs.getLong(KEY_OFF_GENERATION, 0),
                "reason" to (prefs.getString(KEY_OFF_REASON, null) ?: ""),
            )
            prefs.edit().remove(KEY_OFF_GENERATION).remove(KEY_OFF_REASON).commit()
            marker
        }

        /** Whether a network is the phone's Wi-Fi itself, not a VPN running over it. */
        private fun isWifi(caps: NetworkCapabilities?) =
            caps != null && caps.hasTransport(NetworkCapabilities.TRANSPORT_WIFI) &&
                !caps.hasTransport(NetworkCapabilities.TRANSPORT_VPN)

        /**
         * The IPv4 address a computer on the same Wi-Fi reaches the phone at, with the subnet's
         * prefix ("192.168.1.23/24"): the core lets in that subnet only.
         */
        private fun ipv4(props: LinkProperties?): String? = props?.linkAddresses
            ?.firstOrNull {
                val a = it.address
                a is Inet4Address && !a.isLoopbackAddress && !a.isLinkLocalAddress && !a.isAnyLocalAddress
            }
            ?.let { "${it.address.hostAddress}/${it.prefixLength}" }

        /** The phone's Wi-Fi networks now, each with its IPv4 address (null while it has none). */
        private fun wifiNetworks(cm: ConnectivityManager): Map<Network, String?> {
            @Suppress("DEPRECATION")
            val all = cm.allNetworks
            return all.filter { isWifi(cm.getNetworkCapabilities(it)) }.associateWith { ipv4(cm.getLinkProperties(it)) }
        }
    }

    /** The server this service is for; a stop about another one is not ours. */
    private var generation = -1L

    /** Stopping on purpose: the server is gone or going, and the notification must not come back. */
    @Volatile
    private var finishing = false

    private var netThread: HandlerThread? = null
    private var netHandler: Handler? = null
    private var callback: ConnectivityManager.NetworkCallback? = null

    // Touched on the network thread only.
    private val wifi = LinkedHashMap<Network, String?>()
    private var reported: String? = null
    private var reportedOnce = false
    private var retryDelay = RETRY_FIRST_MS
    private val retry = Runnable { report(again = true) }

    override fun onBind(intent: Intent?): IBinder? = null

    override fun onCreate() {
        super.onCreate()
        NativeBridge.init(this)
        instance = this
    }

    override fun onStartCommand(intent: Intent?, flags: Int, startId: Int): Int {
        when (intent?.action) {
            ACTION_OFF -> {
                turnOff()
                return START_NOT_STICKY
            }
            ACTION_SHOW -> {
                generation = intent.getLongExtra(EXTRA_GENERATION, -1)
                finishing = false
                // A started foreground service must show its notification even if it ends at once.
                startInForeground()
                if (Status.parse(NativeBridge.desktopStatus())?.generation != generation) {
                    finish()
                } else {
                    watchWifi()
                }
            }
            // Restarted by the system without an intent: there is no server to show any more.
            else -> finish()
        }
        return START_NOT_STICKY
    }

    /** "Turn off" in the notification: written down first, so Dart finds why the server is gone. */
    private fun turnOff() {
        val status = Status.parse(NativeBridge.desktopStatus())
        if (status != null) {
            markOff(this, status.generation, "user")
            NativeBridge.stopDesktop(status.generation)
        }
        finish()
        onStopped?.invoke()
    }

    /** The core stopped server [stopped] by itself. */
    private fun serverGone(stopped: Long) {
        if (stopped == generation) finish()
    }

    private fun finish() {
        finishing = true
        stopForeground(STOP_FOREGROUND_REMOVE)
        stopSelf()
    }

    override fun onDestroy() {
        instance = null
        callback?.let { cb ->
            runCatching { getSystemService(ConnectivityManager::class.java).unregisterNetworkCallback(cb) }
        }
        callback = null
        netThread?.quitSafely()
        netThread = null
        netHandler = null
        // Without the service nobody keeps the address current: the next start looks again. On
        // the main thread, so it comes before a new instance's onCreate and first report.
        NativeBridge.setDesktopWifi("")
        // Ended by the system rather than by a stop: the server must not run on unseen.
        if (!finishing && generation >= 0 && Status.parse(NativeBridge.desktopStatus())?.generation == generation) {
            markOff(this, generation, "stopped")
            NativeBridge.stopDesktop(generation)
            onStopped?.invoke()
        }
        super.onDestroy()
    }

    /** Follows the Wi-Fi networks and their addresses; reports again on every start command. */
    private fun watchWifi() {
        val handler = netHandler ?: run {
            val thread = HandlerThread("desktop-wifi").also { it.start() }
            netThread = thread
            Handler(thread.looper).also { netHandler = it }
        }
        if (callback != null) {
            handler.post {
                reportedOnce = false
                report()
            }
            return
        }
        val cm = getSystemService(ConnectivityManager::class.java)
        val cb = object : ConnectivityManager.NetworkCallback() {
            override fun onAvailable(network: Network) {
                wifi[network] = ipv4(cm.getLinkProperties(network))
                report()
            }

            override fun onLinkPropertiesChanged(network: Network, props: LinkProperties) {
                wifi[network] = ipv4(props)
                report()
            }

            override fun onLost(network: Network) {
                wifi.remove(network)
                report()
            }
        }
        // Wi-Fi only, with or without internet; NOT_VPN keeps out a VPN that runs over Wi-Fi.
        val request = NetworkRequest.Builder()
            .addTransportType(NetworkCapabilities.TRANSPORT_WIFI)
            .addCapability(NetworkCapabilities.NET_CAPABILITY_NOT_VPN)
            .removeCapability(NetworkCapabilities.NET_CAPABILITY_INTERNET)
            .build()
        // The networks there are now first: the callback names them only a moment later, and
        // with no Wi-Fi at all it says nothing.
        handler.post {
            wifi.putAll(wifiNetworks(cm))
            report()
        }
        callback = cb
        cm.registerNetworkCallback(request, cb, handler)
    }

    /**
     * Tells the core the Wi-Fi address when it changed, or [again] (the same address once more
     * makes a core that could not listen there try again), and shows the new state. On the
     * network thread.
     */
    private fun report(again: Boolean = false) {
        // Stay on the address in use while it is there; another Wi-Fi (if any) only when it goes.
        val address = reported?.takeIf { it in wifi.values } ?: wifi.values.firstOrNull { it != null }
        if (reportedOnce && address == reported && !again && !listenFailed()) return
        if (address != reported) retryDelay = RETRY_FIRST_MS
        reported = address
        reportedOnce = true
        NativeBridge.setDesktopWifi(address ?: "")
        retryWhileFailing()
        main.post { refresh() }
    }

    /** The core could not listen on the Wi-Fi address (another app holds the port). */
    private fun listenFailed() = Status.parse(NativeBridge.desktopStatus())?.state == "error"

    /**
     * While listening on the Wi-Fi address fails, tries again by itself: nothing else would, as
     * long as the Wi-Fi stays the same. Soon at first, then less often. On the network thread.
     */
    private fun retryWhileFailing() {
        val handler = netHandler ?: return
        handler.removeCallbacks(retry)
        if (finishing || !listenFailed()) {
            retryDelay = RETRY_FIRST_MS
            return
        }
        handler.postDelayed(retry, retryDelay)
        retryDelay = (retryDelay * 2).coerceAtMost(RETRY_MAX_MS)
    }

    /** On the main thread, after any stop: a notification posted after it would stay behind. */
    private fun refresh() {
        if (finishing || instance !== this) return
        val notification = notification() ?: return
        getSystemService(NotificationManager::class.java).notify(NOTIFICATION_ID, notification)
    }

    private fun startInForeground() {
        val manager = getSystemService(NotificationManager::class.java)
        manager.createNotificationChannel(
            NotificationChannel(CHANNEL, Texts.desktopChannel(this), NotificationManager.IMPORTANCE_LOW),
        )
        val notification = notification() ?: builder().setContentTitle(Texts.desktopOn(this)).build()
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.UPSIDE_DOWN_CAKE) {
            startForeground(NOTIFICATION_ID, notification, ServiceInfo.FOREGROUND_SERVICE_TYPE_SPECIAL_USE)
        } else {
            startForeground(NOTIFICATION_ID, notification)
        }
    }

    private fun builder(): Notification.Builder = Notification.Builder(this, CHANNEL)
        .setSmallIcon(android.R.drawable.ic_menu_upload)
        .setOngoing(true)
        .setOnlyAlertOnce(true)
        .setShowWhen(false)

    /** Mode and address of the server now; null when it is off. */
    private fun notification(): Notification? {
        val status = Status.parse(NativeBridge.desktopStatus()) ?: return null
        val text = when {
            !status.wifi -> "USB · localhost:${status.port}"
            status.address != null -> "Wi-Fi · ${status.address}:${status.port}"
            status.state == "error" -> Texts.desktopCannotListen(this, status.port)
            else -> Texts.desktopWaitingWifi(this)
        }
        val open = PendingIntent.getActivity(
            this, 4,
            // The screen that is there, also from under a file picker: no second one.
            Intent(this, MainActivity::class.java).setAction(ACTION_OPEN).addFlags(Intent.FLAG_ACTIVITY_CLEAR_TOP),
            PendingIntent.FLAG_IMMUTABLE or PendingIntent.FLAG_UPDATE_CURRENT,
        )
        val off = PendingIntent.getService(
            this, 5, Intent(this, DesktopService::class.java).setAction(ACTION_OFF),
            PendingIntent.FLAG_IMMUTABLE,
        )
        return builder()
            .setContentTitle(Texts.desktopOn(this))
            .setContentText(text)
            .setContentIntent(open)
            .addAction(Notification.Action.Builder(null, Texts.turnOff(this), off).build())
            .build()
    }

    /** The core's `web::status_line`: generation, usb/wifi, port, address, state. */
    private data class Status(val generation: Long, val wifi: Boolean, val port: Int, val address: String?, val state: String) {
        companion object {
            fun parse(line: String): Status? {
                val f = line.split('\t')
                if (f.size < 5) return null
                return Status(
                    generation = f[0].toLongOrNull() ?: return null,
                    wifi = f[1] == "wifi",
                    port = f[2].toIntOrNull() ?: 0,
                    address = f[3].ifEmpty { null },
                    state = f[4],
                )
            }
        }
    }
}
