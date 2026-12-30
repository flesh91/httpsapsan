package io.github.flesh91.httpsapsan

import android.app.KeyguardManager
import android.app.Notification
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.content.pm.PackageManager
import android.graphics.Bitmap
import android.graphics.Canvas
import android.os.Build
import android.os.PowerManager
import android.os.SystemClock
import android.util.Log
import android.util.LruCache
import android.util.TypedValue
import android.view.View
import android.widget.RemoteViews
import android.widget.Toast
import org.json.JSONObject

/**
 * Held requests in a notification that pops up over the app in use, with Let through, Drop and
 * Edit. It lives in the process, not in the UI: it works with the app left or swiped away while
 * capture runs. One request at a time, the oldest; the next one comes as a new notification, so a
 * button never changes under the finger. Its thread runs only while intercept is on and the
 * setting asks for it.
 */
object HoldNotifier {
    const val ACTION_OPEN = "io.github.flesh91.httpsapsan.OPEN_HOLD"
    const val EXTRA_HID = "hid"
    const val EXTRA_EDIT = "edit"
    const val EXTRA_TOKEN = "token"

    /** Goes with [ACTION_OPEN], so no other app can send it: the activity is open to all. */
    internal val token: String = java.util.UUID.randomUUID().toString()
    internal const val EXTRA_ACTION = "action"

    private const val CHANNEL = "held"
    private const val TAG = "held"
    private const val ID = 3

    /** Well under the core's three seconds for a watcher. */
    private const val TICK_MS = 1_000L

    /** A notification just posted is not listed at once: not taken for a dismissed one before. */
    private const val POSTED_MS = 1_500L

    private val lock = Any()
    private var wanted = false
    private var starts = 0
    private var thread: Thread? = null

    /** HttpSapsan itself is in front (not in its floating window): its own screens decide. */
    @Volatile
    var appInFront = false

    /** Until when HttpSapsan is on its way to the front with a held request, see [opening]. */
    @Volatile
    private var openingUntil = 0L

    /**
     * Opened from the notification: until the interface is up and watches by itself, this thread
     * keeps the request held, and pops up nothing over the screen that is opening.
     */
    fun opening(context: Context) {
        openingUntil = SystemClock.elapsedRealtime() + 15_000
        answered(context)
    }

    /** HttpSapsan left the front. */
    fun left() {
        appInFront = false
        openingUntil = 0
    }

    private class Held(val hid: Long, val method: String, val host: String, val path: String, val app: String, val pkg: String, val deadline: Long)

    fun set(context: Context, on: Boolean) {
        val app = context.applicationContext
        synchronized(lock) {
            wanted = on
            if (!on) return
            starts++
            if (thread == null) {
                thread = Thread({ run(app) }, "held-notifier").also { it.isDaemon = true; it.start() }
            }
        }
    }

    /**
     * Whether the notification can pop up: notifications are on, its channel is still set to pop
     * up, and Do Not Disturb is off. One that only lands in the shade would be missed.
     */
    fun canPop(context: Context): Boolean {
        val manager = context.getSystemService(NotificationManager::class.java)
        if (!manager.areNotificationsEnabled()) return false
        val filter = manager.currentInterruptionFilter
        if (filter != NotificationManager.INTERRUPTION_FILTER_ALL && filter != NotificationManager.INTERRUPTION_FILTER_UNKNOWN) {
            return false
        }
        createChannel(context, manager)
        return (manager.getNotificationChannel(CHANNEL)?.importance ?: 0) >= NotificationManager.IMPORTANCE_HIGH
    }

    /** Someone is looking at the phone, and not at HttpSapsan. */
    private fun watched(context: Context): Boolean =
        !appInFront && canPop(context) &&
            context.getSystemService(PowerManager::class.java).isInteractive &&
            !context.getSystemService(KeyguardManager::class.java).isKeyguardLocked

    private fun opening() = SystemClock.elapsedRealtime() < openingUntil

    private fun run(context: Context) {
        val manager = context.getSystemService(NotificationManager::class.java)
        var generation = -1L
        var shown: Held? = null
        var others = 0
        var postedAt = 0L
        // Swiped away by the user: left to the timer, not shown again.
        val dismissed = HashSet<Long>()
        while (true) {
            val start = synchronized(lock) { starts }
            var on = false
            try {
                if (watched(context) || opening()) NativeBridge.interceptHeartbeat()
                val state = JSONObject(NativeBridge.interceptWait(generation, TICK_MS))
                generation = state.getLong("generation")
                on = state.getBoolean("enabled")
                val list = state.getJSONArray("held")
                val held = (0 until list.length()).map { i ->
                    val h = list.getJSONObject(i)
                    Held(h.getLong("hid"), h.getString("method"), h.getString("host"), h.getString("path"), h.getString("app"), h.getString("package"), h.getLong("deadline"))
                }
                dismissed.retainAll(held.map { it.hid }.toSet())
                // Opened in HttpSapsan and left without an answer: shown again.
                if (appInFront || opening()) dismissed.clear()
                shown?.let { s ->
                    if (!appInFront && !opening() && SystemClock.elapsedRealtime() - postedAt > POSTED_MS && manager.activeNotifications.none { it.tag == TAG }) {
                        dismissed.add(s.hid)
                    }
                }
                val waiting = held.filter { it.hid !in dismissed }
                val next = if (on && !opening() && watched(context)) waiting.firstOrNull() else null
                val more = (waiting.size - 1).coerceAtLeast(0)
                if (next == null) {
                    if (shown != null) manager.cancel(TAG, ID)
                } else if (next.hid != shown?.hid || next.deadline != shown.deadline || more != others) {
                    // Another request: taken down first, so it pops up as a new one.
                    if (shown != null && next.hid != shown.hid) manager.cancel(TAG, ID)
                    manager.notify(TAG, ID, build(context, next, more))
                    if (next.hid != shown?.hid) postedAt = SystemClock.elapsedRealtime()
                }
                shown = next
                others = more
            } catch (e: Exception) {
                Log.w("HttpSapsan", "held notification", e)
                SystemClock.sleep(TICK_MS)
                on = true
            }
            synchronized(lock) {
                // Intercept went off (Stop, the switch) or the setting did; a start made meanwhile
                // keeps the thread.
                if (!wanted || (!on && start == starts)) {
                    wanted = false
                    thread = null
                    manager.cancel(TAG, ID)
                    return
                }
            }
        }
    }

    private fun createChannel(context: Context, manager: NotificationManager) {
        // High importance pops up; without sound, as requests may come one after another.
        val channel = NotificationChannel(CHANNEL, Texts.heldChannel(context), NotificationManager.IMPORTANCE_HIGH)
        channel.setSound(null, null)
        channel.enableVibration(false)
        channel.setShowBadge(false)
        manager.createNotificationChannel(channel)
    }

    private fun build(context: Context, h: Held, others: Int): Notification {
        val builder = Notification.Builder(context, CHANNEL)
        val about = listOf(h.app, if (others > 0) "+$others" else "").filter { it.isNotEmpty() }.joinToString(" · ")
        if (about.isNotEmpty()) builder.setSubText(about)
        return builder
            // Taken down by the system too, should this process die with it on screen.
            .setTimeoutAfter((h.deadline - System.currentTimeMillis()).coerceAtLeast(0) + 1_000)
            .setSmallIcon(R.drawable.ic_held)
            .setContentTitle("${h.method} ${h.host}")
            .setContentText(h.path)
            // The system draws its buttons as plain text; these have a colour each.
            .setStyle(Notification.DecoratedCustomViewStyle())
            .setCustomContentView(view(context, h, R.layout.notification_held, about))
            .setCustomHeadsUpContentView(buttons(context, h, about))
            .setCustomBigContentView(buttons(context, h, null).apply { setInt(R.id.held_path, "setMaxLines", 3) })
            .setWhen(h.deadline)
            .setShowWhen(true)
            .setUsesChronometer(true)
            .setChronometerCountDown(true)
            .setAutoCancel(true)
            .setOnlyAlertOnce(true)
            .setVisibility(Notification.VISIBILITY_SECRET)
            .setContentIntent(open(context, h.hid, edit = false))
            // A watch does not show these views: it gets the same answers as buttons of its own.
            .extend(
                Notification.WearableExtender()
                    .addAction(Notification.Action.Builder(null, Texts.letThrough(context), decide(context, h.hid, "forward")).build())
                    .addAction(Notification.Action.Builder(null, Texts.drop(context), decide(context, h.hid, "drop")).build()),
            )
            .build()
    }

    /** The icons drawn so far, by package: a held request's notification is built several times. */
    private val icons = LruCache<String, Bitmap>(8)

    /** The app's icon, or null for an app not known or gone. */
    private fun icon(context: Context, pkg: String): Bitmap? {
        if (pkg.isEmpty()) return null
        icons.get(pkg)?.let { return it }
        return try {
            val px = (32 * context.resources.displayMetrics.density).toInt()
            val bitmap = Bitmap.createBitmap(px, px, Bitmap.Config.ARGB_8888)
            val drawable = context.packageManager.getApplicationIcon(pkg)
            drawable.setBounds(0, 0, px, px)
            drawable.draw(Canvas(bitmap))
            bitmap.also { icons.put(pkg, it) }
        } catch (_: PackageManager.NameNotFoundException) {
            null
        }
    }

    /**
     * The request itself. With [about] (the app, how many more wait) the view stands alone: since
     * Android 12 the system's line with that and the countdown is only in the unfolded form, so
     * the view shows them itself.
     */
    private fun view(context: Context, h: Held, layout: Int, about: String?) = RemoteViews(context.packageName, layout).apply {
        val alone = about != null && Build.VERSION.SDK_INT >= Build.VERSION_CODES.S
        setTextViewText(R.id.held_title, "${h.method} ${h.host}")
        setTextViewText(R.id.held_path, if (alone && !about.isNullOrEmpty()) "$about · ${h.path}" else h.path)
        icon(context, h.pkg)?.let {
            setImageViewBitmap(R.id.held_app, it)
            setViewVisibility(R.id.held_app, View.VISIBLE)
        }
        if (alone) {
            val left = h.deadline - System.currentTimeMillis()
            setChronometer(R.id.held_time, SystemClock.elapsedRealtime() + left, null, true)
            setChronometerCountDown(R.id.held_time, true)
            setViewVisibility(R.id.held_time, View.VISIBLE)
        }
    }

    private fun buttons(context: Context, h: Held, about: String?) = view(context, h, R.layout.notification_held_buttons, about).apply {
        val scale = context.resources.configuration.fontScale
        // What pops up has a limited height: in large text the second line gives way to the buttons.
        if (about != null && scale > 1.3f) setViewVisibility(R.id.held_line, View.GONE)
        for ((button, text) in listOf(
            R.id.held_forward to Texts.letThrough(context), R.id.held_drop to Texts.drop(context), R.id.held_edit to Texts.edit(context),
        )) {
            setTextViewText(button, text)
            // Three words share the row: they grow with the font only so far.
            setTextViewTextSize(button, TypedValue.COMPLEX_UNIT_DIP, 13 * scale.coerceIn(0.85f, 1.2f))
        }
        setOnClickPendingIntent(R.id.held_forward, decide(context, h.hid, "forward"))
        setOnClickPendingIntent(R.id.held_drop, decide(context, h.hid, "drop"))
        setOnClickPendingIntent(R.id.held_edit, open(context, h.hid, edit = true))
    }

    /** Request codes of their own per request and button: an older notification keeps its request. */
    private fun code(hid: Long, button: Int) = (hid * 4 + button).toInt()

    private const val FLAGS = PendingIntent.FLAG_IMMUTABLE or PendingIntent.FLAG_UPDATE_CURRENT

    private fun decide(context: Context, hid: Long, action: String): PendingIntent = PendingIntent.getBroadcast(
        context, code(hid, if (action == "forward") 0 else 1),
        Intent(context, HoldReceiver::class.java).putExtra(EXTRA_HID, hid).putExtra(EXTRA_ACTION, action),
        FLAGS,
    )

    private fun open(context: Context, hid: Long, edit: Boolean): PendingIntent = PendingIntent.getActivity(
        context, code(hid, if (edit) 3 else 2),
        Intent(context, MainActivity::class.java).setAction(ACTION_OPEN).putExtra(EXTRA_HID, hid).putExtra(EXTRA_EDIT, edit)
            .putExtra(EXTRA_TOKEN, token)
            // The screen that is there, also from under a file picker: no second one.
            .addFlags(Intent.FLAG_ACTIVITY_CLEAR_TOP),
        FLAGS,
    )

    /** A button was pressed: the notification goes at once, the thread then shows the next. */
    internal fun answered(context: Context) {
        context.getSystemService(NotificationManager::class.java).cancel(TAG, ID)
    }
}

/** Let through and Drop of [HoldNotifier]'s notification. */
class HoldReceiver : BroadcastReceiver() {
    override fun onReceive(context: Context, intent: Intent) {
        val hid = intent.getLongExtra(HoldNotifier.EXTRA_HID, -1)
        val action = intent.getStringExtra(HoldNotifier.EXTRA_ACTION) ?: return
        NativeBridge.init(context)
        // Taken down before the answer: right after that the thread may post the next request.
        HoldNotifier.answered(context)
        if (!NativeBridge.interceptDecide(hid, action)) {
            Toast.makeText(context, Texts.notHeld(context), Toast.LENGTH_SHORT).show()
        }
    }
}
