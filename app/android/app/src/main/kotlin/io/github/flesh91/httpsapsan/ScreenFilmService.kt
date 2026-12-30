package io.github.flesh91.httpsapsan

import android.app.KeyguardManager
import android.app.Service
import android.content.Context
import android.content.Intent
import android.content.pm.ServiceInfo
import android.content.res.Configuration
import android.graphics.Bitmap
import android.graphics.PixelFormat
import android.hardware.HardwareBuffer
import android.hardware.display.DisplayManager
import android.hardware.display.VirtualDisplay
import android.media.Image
import android.media.ImageReader
import android.media.projection.MediaProjection
import android.media.projection.MediaProjectionManager
import android.os.Build
import android.os.Handler
import android.os.HandlerThread
import android.os.IBinder
import android.os.PowerManager
import android.util.DisplayMetrics
import android.util.Log
import android.view.WindowManager
import java.io.ByteArrayOutputStream
import java.nio.ByteOrder
import kotlin.concurrent.thread
import kotlin.math.roundToInt

/**
 * Films the screen for the steps (`steps.rs`), while the user lets it. A service of its own:
 * Android ends the filming when it likes (the phone is locked, another app films, a tap on the chip
 * in the status bar), and the capture goes on without it. The notification is that of the capture.
 *
 * No video is made and nothing is copied while it films: the last few frames stay where the screen
 * was drawn, small, and come only when it changes; a few of their pixels tell how much it did. The
 * core says which frames belong to a step; those alone are read, packed and given to it.
 */
class ScreenFilmService : Service() {

    companion object {
        private const val EXTRA_CODE = "code"
        private const val EXTRA_DATA = "data"

        /** The longer side of a picture, in pixels: the text on it can still be read. */
        private const val LONG_SIDE = 1280
        private const val QUALITY = 80

        /** Frames in hand, and how far apart while the screen moves: together more than [TAP_MS]. */
        private const val FRAMES = 5
        private const val APART_MS = 150L

        /** A tap comes so long before its request at most; the next screen is often there by then. */
        private const val TAP_MS = 500L

        /** While the screen moves it is looked at this often. */
        private const val LOOK_MS = 100L

        /** Nothing new for so long: the screen holds still. One that never does is taken after [MOVING_MS]. */
        private const val STILL_MS = 400L
        private const val MOVING_MS = 2_500L

        /** HttpSapsan, or the lock screen, still leaves the screen for so long after an app came to the front. */
        private const val LEAVING_MS = 700L

        @Volatile
        var running = false
            private set

        /** HttpSapsan is over the whole screen, not beside the app that is filmed. */
        @Volatile
        var covered = false

        /**
         * The whole screen is filmed, HttpSapsan with it: always before Android 14, and such a filming
         * begins with it. That of one app shows nothing else. Android does not say what was chosen.
         */
        @Volatile
        var whole: Boolean? = null
            private set

        /** [whole] is known now. */
        @Volatile
        var onKnown: (() -> Unit)? = null

        /** Tells Flutter that the filming ended. */
        @Volatile
        var onStopped: (() -> Unit)? = null

        /** A picture as the core keeps it. */
        fun pack(picture: Bitmap): ByteArray {
            val out = ByteArrayOutputStream(64 * 1024)
            @Suppress("DEPRECATION")
            val format = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.R) Bitmap.CompressFormat.WEBP_LOSSY else Bitmap.CompressFormat.WEBP
            picture.compress(format, QUALITY, out)
            return out.toByteArray()
        }

        /** [code] and [data]: the answer to `createScreenCaptureIntent`, good for one filming. */
        fun start(context: Context, code: Int, data: Intent) {
            context.startForegroundService(
                Intent(context, ScreenFilmService::class.java).putExtra(EXTRA_CODE, code).putExtra(EXTRA_DATA, data),
            )
        }

        fun stop(context: Context) {
            context.stopService(Intent(context, ScreenFilmService::class.java))
        }
    }

    /**
     * [none]: no app was on the screen, but HttpSapsan or the lock screen. [clear]: when nothing of
     * them is left there. [from]: what the image is of.
     */
    private class Frame(val image: Image, val from: ImageReader, val at: Long, val none: Boolean, val clear: Long) {
        /** When the next one came, kept or not. */
        var next = Long.MAX_VALUE
    }

    /** A picture of the screen after the answers, asked for and not taken yet. */
    private class Awaited(val step: Long, val at: Long)

    private val camera = HandlerThread("film").apply { start() }
    private val handler by lazy { Handler(camera.looper) }
    private val power by lazy { getSystemService(PowerManager::class.java) }
    private val keyguard by lazy { getSystemService(KeyguardManager::class.java) }

    // From here to [seen]: on the handler's thread only.
    private var projection: MediaProjection? = null
    private var display: VirtualDisplay? = null
    @Volatile
    private var reader: ImageReader? = null
    private var width = 0
    private var height = 0

    private val seen = ScreenLook()

    /** Oldest first; guards the images: one is closed only when nobody reads it. */
    private val frames = ArrayDeque<Frame>()

    /** The last look at HttpSapsan, while it is among [frames]. */
    private var ours: Frame? = null

    /** The app chosen for the filming is on the screen; always, when the whole screen is filmed. */
    @Volatile
    private var visible = true

    /** It was not between these: the black of that time is no protected screen. */
    @Volatile
    private var away = 0L..0L

    /** When it came to the screen. On the handler's thread only. */
    private var backAt = 0L

    @Volatile
    private var leftAt = 0L

    /** When the phone was last seen to be unlocked. On the handler's thread only. */
    private var openAt = 0L

    override fun onBind(intent: Intent?): IBinder? = null

    override fun onStartCommand(intent: Intent?, flags: Int, startId: Int): Int {
        // Android asks for this order: the consent, the foreground service, the projection.
        startForeground(
            CaptureVpnService.NOTIFICATION_ID, CaptureVpnService.notification(this, filming = true),
            ServiceInfo.FOREGROUND_SERVICE_TYPE_MEDIA_PROJECTION,
        )
        handler.post { if (projection == null && !begin(intent)) stopSelf() }
        return START_NOT_STICKY
    }

    private fun begin(intent: Intent?): Boolean {
        @Suppress("DEPRECATION")
        val data = intent?.getParcelableExtra<Intent>(EXTRA_DATA) ?: return false
        return try {
            val granted = getSystemService(MediaProjectionManager::class.java)
                .getMediaProjection(intent.getIntExtra(EXTRA_CODE, 0), data) ?: return false
            projection = granted
            granted.registerCallback(ended, handler)
            val (w, h, density) = screen()
            size(w, h)
            val target = newReader()
            reader = target
            display = granted.createVirtualDisplay(
                "HttpSapsan", width, height, density,
                DisplayManager.VIRTUAL_DISPLAY_FLAG_AUTO_MIRROR, target.surface, null, handler,
            )
            whole = if (Build.VERSION.SDK_INT < Build.VERSION_CODES.UPSIDE_DOWN_CAKE) true else null
            running = true
            onKnown?.invoke()
            NativeBridge.filming(true)
            thread(name = "film-steps") { follow() }
            true
        } catch (e: Exception) {
            // The consent was used already, or Android took it back.
            Log.w("HttpSapsan", "film", e)
            false
        }
    }

    private val ended = object : MediaProjection.Callback() {
        override fun onStop() = stopSelf()

        override fun onCapturedContentResize(width: Int, height: Int) = resize(width, height)

        override fun onCapturedContentVisibilityChanged(isVisible: Boolean) {
            // Of the whole screen Android says so when the phone is off, and never takes it back:
            // [locked] knows better.
            if (whole == true) return
            val now = System.currentTimeMillis()
            // The black may come a little before Android says why.
            if (!isVisible) away = now - TAP_MS..Long.MAX_VALUE else if (!visible) away = away.first..now
            visible = isVisible
            if (isVisible) backAt = now
        }
    }

    // Before Android 14 nothing else tells that the screen was turned.
    override fun onConfigurationChanged(newConfig: Configuration) {
        super.onConfigurationChanged(newConfig)
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.UPSIDE_DOWN_CAKE) {
            handler.post { screen().let { (w, h) -> resize(w, h) } }
        }
    }

    /** The screen's size in pixels and its density. */
    private fun screen(): Triple<Int, Int, Int> {
        val windows = getSystemService(WindowManager::class.java)
        val density = resources.configuration.densityDpi
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.R) {
            val bounds = windows.maximumWindowMetrics.bounds
            return Triple(bounds.width(), bounds.height(), density)
        }
        val metrics = DisplayMetrics()
        @Suppress("DEPRECATION")
        windows.defaultDisplay.getRealMetrics(metrics)
        return Triple(metrics.widthPixels, metrics.heightPixels, density)
    }

    private fun size(w: Int, h: Int) {
        val scale = minOf(1f, LONG_SIDE.toFloat() / maxOf(w, h))
        width = (w * scale).roundToInt().coerceAtLeast(1)
        height = (h * scale).roundToInt().coerceAtLeast(1)
    }

    /** One consent is good for one display: a turned screen gets another surface, not another display. */
    private fun resize(w: Int, h: Int) {
        val shown = display ?: return
        if (w <= 0 || h <= 0) return
        val before = width to height
        size(w, h)
        if (before == width to height) return
        val old = reader
        val target = newReader()
        reader = target
        val density = resources.configuration.densityDpi
        // Since version 14 Android lays the screen out for the surface it finds as the size changes:
        // were it still the old one, the screen would be small and at a side of the new one. Before,
        // the size goes first, for the new surface to get nothing of the old size.
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.UPSIDE_DOWN_CAKE) {
            shown.surface = target.surface
            shown.resize(width, height, density)
        } else {
            shown.resize(width, height, density)
            shown.surface = target.surface
        }
        // The looks from before the turn are kept: a request that came with it is asked about after it.
        synchronized(frames) { if (frames.none { it.from === old }) old?.close() else old?.discardFreeBuffers() }
    }

    private fun newReader(): ImageReader = ImageReader.newInstance(
        width, height, PixelFormat.RGBA_8888, FRAMES + 2,
        HardwareBuffer.USAGE_GPU_SAMPLED_IMAGE or HardwareBuffer.USAGE_CPU_READ_OFTEN,
    ).apply { setOnImageAvailableListener(::arrived, handler) }

    private fun arrived(from: ImageReader) {
        val image = runCatching { from.acquireLatestImage() }.getOrNull() ?: return
        val now = System.currentTimeMillis()
        val all = whole ?: covered.also {
            whole = it
            onKnown?.invoke()
        }
        val shut = all && !covered && now - openAt >= LOOK_MS && locked().also { if (!it) openAt = now }
        synchronized(frames) {
            if (from !== reader) return image.close()
            val last = frames.lastOrNull()?.apply { next = minOf(next, now) }
            // Android says that HttpSapsan left before the app that opens is drawn: what is seen
            // until then is still HttpSapsan.
            val own = all && covered
            val none = own || shut || ours?.let { alike(it.image, image) } == true
            if (none || last?.none == true) leftAt = now + LEAVING_MS
            // While the screen moves only the newest changes: the others keep their distance. One that
            // stayed on the screen is not lost, however soon it came after another.
            if (last != null && last !== ours && frames.size > 1 && now - last.at < APART_MS && last.at - frames[frames.size - 2].at < APART_MS) {
                close(frames.removeLast())
            }
            frames.addLast(Frame(image, from, now, none, leftAt).also { if (own) ours = it })
            while (frames.size > FRAMES) close(frames.removeFirst())
        }
        again()
    }

    private val look: Runnable = Runnable {
        val now = System.currentTimeMillis()
        // An app that comes back as it left did not change, though it slides in.
        if (now - backAt < MOVING_MS && now - (synchronized(frames) { frames.lastOrNull()?.at } ?: now) < STILL_MS) return@Runnable again()
        // What moves in HttpSapsan or on the lock screen has nothing to do with the requests.
        val at = synchronized(frames) {
            frames.lastOrNull()?.takeIf { visible && it.at >= it.clear && runCatching { !gone(it) && changed(it.image) }.getOrDefault(true) }?.at
        }
        if (at != null) NativeBridge.screenChanged(at)
    }

    private fun again() {
        if (!handler.hasCallbacks(look)) handler.postDelayed(look, LOOK_MS)
    }

    private fun changed(image: Image): Boolean {
        val plane = image.planes[0]
        val pixels = plane.buffer.order(ByteOrder.nativeOrder()).asIntBuffer()
        // The status bar shows in the filming of the whole screen.
        return seen.changed(pixels, image.width, image.height, plane.rowStride / 4, if (whole == true) image.height / 16 else 0)
    }

    private fun alike(one: Image, other: Image): Boolean {
        val a = one.planes[0]
        val b = other.planes[0]
        return one.width == other.width && one.height == other.height && a.rowStride == b.rowStride && ScreenLook.alike(
            a.buffer.order(ByteOrder.nativeOrder()).asIntBuffer(), b.buffer.order(ByteOrder.nativeOrder()).asIntBuffer(),
            one.width, one.height, a.rowStride / 4,
        )
    }

    private fun drop() = synchronized(frames) {
        while (frames.isNotEmpty()) close(frames.removeFirst())
    }

    /** One that is no longer among [frames], and its reader with the last of those from before a turn. */
    private fun close(frame: Frame) {
        frame.image.close()
        if (frame === ours) ours = null
        if (frame.from !== reader && frames.none { it.from === frame.from }) frame.from.close()
    }

    /** Gives the core the pictures it asks for, until the filming ends. */
    private fun follow() {
        val after = ArrayList<Awaited>()
        while (running) {
            val wanted = NativeBridge.framesWanted(if (after.isEmpty()) 10_000 else 100) ?: LongArray(0)
            for (i in 0 until wanted.size / 3) {
                val step = wanted[i * 3]
                val at = wanted[i * 3 + 2]
                if (wanted[i * 3 + 1] == 0L) give(step, at) else after.add(Awaited(step, at))
            }
            val now = System.currentTimeMillis()
            val newest = synchronized(frames) { frames.lastOrNull()?.at } ?: 0
            val ready = after.filter { now - maxOf(newest, it.at) >= STILL_MS || now - it.at >= MOVING_MS }
            ready.forEach { give(it.step, null) }
            after.removeAll(ready.toSet())
        }
    }

    /** The screen from before [step], whose first request came at [began]; null: the one after it, as it is now. */
    private fun give(step: Long, began: Long?) {
        var secret = false
        val shot = try {
            synchronized(frames) {
                val frame = choose(began)?.takeIf { !gone(it) }
                secret = frame != null && black(frame.image)
                frame?.takeIf { !secret }?.let(::read)
            }
        } catch (e: Exception) {
            Log.w("HttpSapsan", "frame", e)
            null
        }
        NativeBridge.putFrame(step, began == null, shot?.width ?: 0, shot?.height ?: 0, shot?.let(::pack), secret)
        shot?.recycle()
    }

    /**
     * Since version 15 Android ends the filming of the whole screen when the phone is locked. Before,
     * the black of the screen that is off would pass for a protected one.
     */
    private fun locked() = !power.isInteractive || keyguard.isKeyguardLocked

    /** None while the app that is filmed is not on the screen, or HttpSapsan is over it. */
    private fun choose(began: Long?): Frame? {
        if (!visible || whole == true && (covered || locked())) return null
        // One drawn as HttpSapsan left shows the app if it was still there when nothing more could be left.
        val now = System.currentTimeMillis()
        val shown = frames.filter { !it.none && minOf(it.next, now) >= it.clear }
        if (began == null) return shown.lastOrNull()
        // With none so old in hand the oldest, unless the app came to the screen later than that.
        return shown.lastOrNull { it.at <= began - TAP_MS }
            ?: shown.firstOrNull()?.takeIf { it.at <= began || frames.size == FRAMES && began >= leftAt }
    }

    private fun read(frame: Frame): Bitmap? {
        val buffer = frame.image.hardwareBuffer ?: return null
        return buffer.use { b ->
            val drawn = Bitmap.wrapHardwareBuffer(b, null) ?: return null
            drawn.copy(Bitmap.Config.ARGB_8888, false).also { drawn.recycle() }
        }
    }

    /** Black because the app was not on the screen. */
    private fun gone(frame: Frame) = frame.at in away && black(frame.image)

    /**
     * Nothing but black where the app is: Android draws a protected screen so. The status and
     * navigation bars are left out, they show in the filming of the whole screen.
     */
    private fun black(image: Image): Boolean {
        val plane = image.planes[0]
        val pixels = plane.buffer.order(ByteOrder.nativeOrder()).asIntBuffer()
        val margin = image.height / 10
        for (y in margin until image.height - margin step 8) {
            for (x in 0 until image.width step 8) if (pixels.get(y * (plane.rowStride / 4) + x) and 0xFFFFFF != 0) return false
        }
        return true
    }

    override fun onDestroy() {
        // After [begin], should it be under way.
        handler.post(::finish)
        camera.quitSafely()
        super.onDestroy()
    }

    private fun finish() {
        val filmed = running
        running = false
        whole = null
        // Wakes the thread in [follow]: what is still awaited gets no picture.
        if (filmed) NativeBridge.filming(false)
        projection?.let {
            it.unregisterCallback(ended)
            it.stop()
        }
        display?.release()
        val last = reader
        reader = null
        drop()
        last?.close()
        CaptureVpnService.filmEnded()
        // Also when it never began: the answer to the question was yes.
        onStopped?.invoke()
    }
}
