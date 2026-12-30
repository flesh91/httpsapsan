package io.github.flesh91.httpsapsan

import android.app.ActivityManager
import android.app.PictureInPictureParams
import android.content.Context
import android.content.Intent
import android.content.res.Configuration
import android.content.pm.ApplicationInfo
import android.content.pm.PackageManager
import android.graphics.Bitmap
import android.graphics.Canvas
import android.graphics.PixelFormat
import android.net.ConnectivityManager
import android.net.VpnService
import android.os.Build
import android.os.Bundle
import android.util.Rational
import android.view.View
import android.view.WindowInsets
import android.view.WindowInsetsAnimation
import android.widget.Toast
import android.os.Handler
import android.os.Looper
import androidx.core.content.ContextCompat
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.android.FlutterSurfaceView
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel
import java.io.ByteArrayOutputStream
import java.lang.ref.WeakReference
import java.net.Inet4Address
import java.util.concurrent.Executors

private const val PIP_ACTION = "io.github.flesh91.httpsapsan.PIP_ACTION"

class MainActivity : FlutterActivity() {
    private val io = Executors.newCachedThreadPool()
    private val main = Handler(Looper.getMainLooper())
    private var channel: MethodChannel? = null

    /** Everything that needs root: each build has its own (see build.gradle.kts), empty in the Play one. */
    private val root = RootFeatures(this, io, main) { channel }

    private var pendingPrepare: MethodChannel.Result? = null
    private var pendingPick: MethodChannel.Result? = null
    private var pendingCopy: MethodChannel.Result? = null
    private var pendingFilm: MethodChannel.Result? = null

    /** Opened from the desktop mode's notification: Dart shows that screen once it asks. */
    private var openDesktop = false

    /** Opened from a held request's notification: its id and whether to edit it, until Dart asks. */
    private var openHold: Map<String, Any>? = null

    companion object {
        private const val REQUEST_VPN = 41
        private const val REQUEST_PICK = 42
        private const val REQUEST_PICK_COPY = 43
        private const val REQUEST_FILM = 44

        /** The largest body file of a mock rule (the core's mock::FILE_MAX). */
        private const val MOCK_FILE_LIMIT = 100L * 1024 * 1024

        /** All mock body files together (the core's mock::DIR_MAX). */
        private const val MOCK_DIR_LIMIT = 1024L * 1024 * 1024

        /** The largest file [pickFile] reads: a body is held in memory whole. */
        private const val PICK_LIMIT = 50L * 1024 * 1024

        /** As the icon opens it: the screen that is there comes to the front, no second one. */
        fun openIntent(context: Context): Intent = Intent(Intent.ACTION_MAIN)
            .addCategory(Intent.CATEGORY_LAUNCHER)
            .setClass(context, MainActivity::class.java)
            .addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)

        /** The one screen of the process, the newest; see [closeOld]. Main thread only. */
        private var only: WeakReference<MainActivity>? = null
    }

    override fun onCreate(savedInstanceState: Bundle?) {
        NativeBridge.init(this)
        val old = only?.get()?.takeUnless { it.isFinishing || it.isDestroyed }
        only = WeakReference(this)
        super.onCreate(savedInstanceState)
        AppTheme.paintWindow(this)
        old?.let(::closeOld)
        forgetOldCards()
        watchKeyboard()
        // Not when the activity is only recreated: that intent was handled already.
        openDesktop = savedInstanceState == null && intent?.action == DesktopService.ACTION_OPEN
        if (savedInstanceState == null) takeHold(intent)
        val filter = android.content.IntentFilter(PIP_ACTION)
        // Not exported on any version: before Android 13 a permission only this app holds guards it,
        // or any app could start and stop capture and decide on held requests.
        ContextCompat.registerReceiver(this, pipReceiver, filter, ContextCompat.RECEIVER_NOT_EXPORTED)
    }

    override fun onDestroy() {
        runCatching { unregisterReceiver(pipReceiver) }
        if (only?.get() === this) only = null
        super.onDestroy()
    }

    /**
     * Another HttpSapsan screen is open still. The recent apps keep the card of an earlier run
     * (stopped by force, or updated), and a tap on it opens a second screen beside the first. The
     * core sends requests to the newest one and the services report to it, so the older would go on
     * showing a capture that has ended. It closes. The other way round, going back to the older
     * one, is up to Android: it may refuse that, or open one more screen instead.
     */
    private fun closeOld(old: MainActivity) {
        // With its card, unless this screen is in the same one.
        if (old.taskId != taskId) old.finishAndRemoveTask() else old.finish()
    }

    /** Cards of earlier runs in the recent apps: a tap on one would open a second screen. */
    private fun forgetOldCards() {
        val tasks = runCatching { getSystemService(ActivityManager::class.java).appTasks }.getOrNull() ?: return
        for (task in tasks) runCatching {
            val info = task.taskInfo
            if (info.taskId != taskId && info.numActivities == 0) task.finishAndRemoveTask()
        }
    }

    /**
     * While the keyboard slides, Flutter keeps the edges of the screen that Android announced at the
     * start and applies them at the end. Back in the app after Home with the keyboard open, Android
     * may announce them before the start: Flutter then applied those of the time before, with a
     * keyboard that is gone. The Start button stayed away and the navigation went under the
     * system's. It gets the latest ones right before the end here; this view hears of it first.
     */
    private fun watchKeyboard() {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.R) return
        val content = findViewById<View>(android.R.id.content)
        var latest: WindowInsets? = null
        content.setOnApplyWindowInsetsListener { view, insets ->
            latest = insets
            view.onApplyWindowInsets(insets)
        }
        content.setWindowInsetsAnimationCallback(
            object : WindowInsetsAnimation.Callback(DISPATCH_MODE_CONTINUE_ON_SUBTREE) {
                override fun onProgress(insets: WindowInsets, running: MutableList<WindowInsetsAnimation>) = insets

                override fun onEnd(animation: WindowInsetsAnimation) {
                    if (animation.typeMask and WindowInsets.Type.ime() == 0) return
                    latest?.let { findViewById<View>(FLUTTER_VIEW_ID)?.dispatchApplyWindowInsets(it) }
                    // And once more after it, for a change that came while the keyboard moved.
                    content.requestApplyInsets()
                }
            },
        )
    }

    override fun onNewIntent(intent: Intent) {
        super.onNewIntent(intent)
        if (intent.action == DesktopService.ACTION_OPEN) {
            openDesktop = true
            channel?.invokeMethod("openDesktop", null)
        }
        if (takeHold(intent)) channel?.invokeMethod("openHold", null)
    }

    /** Edit or a tap on a held request's notification. */
    private fun takeHold(intent: Intent?): Boolean {
        // Not from the recent apps, which start the task with its last intent again.
        if (intent?.action != HoldNotifier.ACTION_OPEN || intent.flags and Intent.FLAG_ACTIVITY_LAUNCHED_FROM_HISTORY != 0) return false
        if (intent.getStringExtra(HoldNotifier.EXTRA_TOKEN) != HoldNotifier.token) return false
        val hid = intent.getLongExtra(HoldNotifier.EXTRA_HID, -1)
        val edit = intent.getBooleanExtra(HoldNotifier.EXTRA_EDIT, false)
        // At once, before the interface is up: the timer is short.
        HoldNotifier.opening(this)
        if (edit) NativeBridge.interceptDecide(hid, "edit")
        openHold = mapOf("hid" to hid, "edit" to edit)
        return true
    }

    /**
     * The buttons of the picture-in-picture window: clear the list, stop capture, and for a held
     * request let it through or drop it ("forward:<hid>", "drop:<hid>": Dart decides).
     */
    private val pipReceiver = object : android.content.BroadcastReceiver() {
        override fun onReceive(context: android.content.Context, intent: Intent) {
            channel?.invokeMethod("pipAction", intent.getStringExtra("action"))
        }
    }

    private fun pipAction(action: String, icon: Int, title: String, code: Int): android.app.RemoteAction {
        // One request code per button: FLAG_UPDATE_CURRENT puts the new extra (another held
        // request's id) into the same PendingIntent. No data on the intent: the receiver's filter
        // has only the action and would not match it.
        val intent = Intent(PIP_ACTION).setPackage(packageName).putExtra("action", action)
        val pending = android.app.PendingIntent.getBroadcast(
            this, code, intent,
            android.app.PendingIntent.FLAG_IMMUTABLE or android.app.PendingIntent.FLAG_UPDATE_CURRENT,
        )
        return android.app.RemoteAction(android.graphics.drawable.Icon.createWithResource(this, icon), title, title, pending)
    }

    // Under an opaque SurfaceView Android keeps a black layer, and the see-through floating window
    // would only darken against it. A format with alpha has none; Flutter paints every pixel anyway.
    override fun onFlutterSurfaceViewCreated(flutterSurfaceView: FlutterSurfaceView) {
        super.onFlutterSurfaceViewCreated(flutterSurfaceView)
        flutterSurfaceView.holder.setFormat(PixelFormat.TRANSLUCENT)
    }

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        NativeBridge.init(this)
        channel = MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "netsieve/host").also {
            it.setMethodCallHandler(::onCall)
        }
        CaptureVpnService.onStopped = {
            main.post {
                updatePip()
                channel?.invokeMethod("captureStopped", null)
            }
        }
        DesktopService.onStopped = {
            main.post { channel?.invokeMethod("desktopStopped", null) }
        }
        ScreenFilmService.onKnown = { main.post { updatePip() } }
        ScreenFilmService.onStopped = {
            main.post {
                updatePip()
                channel?.invokeMethod("filmStopped", null)
            }
        }
        io.execute { StepsReport.clear(this) }
    }

    private fun background(result: MethodChannel.Result, block: () -> Any?) {
        io.execute {
            try {
                val value = block()
                main.post { result.success(value) }
            } catch (e: Exception) {
                main.post { result.error("failed", RootFeatures.neutral(e.message ?: e.toString()), null) }
            }
        }
    }

    private fun onCall(call: MethodCall, result: MethodChannel.Result) {
        if (root.onCall(call, result)) return
        when (call.method) {
            "filesDir" -> result.success(filesDir.absolutePath)
            "version" -> result.success(packageManager.getPackageInfo(packageName, 0).versionName)
            "sdkInt" -> result.success(android.os.Build.VERSION.SDK_INT)
            "prepareVpn" -> {
                val intent = VpnService.prepare(this)
                if (intent == null) {
                    result.success(true)
                } else {
                    pendingPrepare = result
                    @Suppress("DEPRECATION")
                    startActivityForResult(intent, REQUEST_VPN)
                }
            }
            "dnsServer" -> result.success(systemDns())
            "privateDns" -> result.success(privateDns())
            "openNetworkSettings" -> {
                // Android has no public screen for private DNS alone: it is listed on this one.
                runCatching { startActivity(Intent(android.provider.Settings.ACTION_WIRELESS_SETTINGS)) }
                    .onFailure { startActivity(Intent(android.provider.Settings.ACTION_SETTINGS)) }
                result.success(null)
            }
            "startVpn" -> {
                val config = CaptureVpnService.Config(
                    allowed = call.argument<List<String>>("allowed") ?: emptyList(),
                    disallowed = call.argument<List<String>>("disallowed") ?: emptyList(),
                    mtu = call.argument<Int>("mtu") ?: 1500,
                    ipv6 = hasGlobalIpv6(),
                )
                startCapture(config) { fd ->
                    main.post {
                        updatePip()
                        result.success(fd)
                    }
                }
            }
            "stopVpn" -> {
                stopCaptureService()
                main.postDelayed({ updatePip() }, 300)
                result.success(null)
            }
            "vpnRunning" -> result.success(CaptureVpnService.running)
            // Android's question would open inside the floating window: null, it was not asked.
            "startFilm" -> if (isInPictureInPictureMode) result.success(null) else {
                pendingFilm = result
                val manager = getSystemService(android.media.projection.MediaProjectionManager::class.java)
                @Suppress("DEPRECATION")
                startActivityForResult(manager.createScreenCaptureIntent(), REQUEST_FILM)
            }
            "stopFilm" -> {
                ScreenFilmService.stop(this)
                result.success(null)
            }
            "filming" -> result.success(ScreenFilmService.running)
            "desktopService" -> {
                try {
                    DesktopService.start(this, call.argument<Number>("generation")!!.toLong())
                    result.success(null)
                } catch (e: Exception) {
                    // Android refuses a foreground service started from the background.
                    result.error("failed", e.message ?: e.toString(), null)
                }
            }
            "stopDesktopService" -> {
                DesktopService.stop(this)
                result.success(null)
            }
            "takeDesktopOff" -> result.success(DesktopService.takeOff(this))
            "desktopNotificationShown" -> result.success(DesktopService.notificationShown(this))
            "repostDesktopNotification" -> {
                DesktopService.repost()
                result.success(null)
            }
            "openNotificationSettings" -> {
                // The app's notification settings: the permission switch and each channel.
                val intent = Intent(android.provider.Settings.ACTION_APP_NOTIFICATION_SETTINGS)
                    .putExtra(android.provider.Settings.EXTRA_APP_PACKAGE, packageName)
                val details = Intent(android.provider.Settings.ACTION_APPLICATION_DETAILS_SETTINGS, android.net.Uri.parse("package:$packageName"))
                runCatching { startActivity(intent) }.onFailure { startActivity(details) }
                result.success(null)
            }
            "setHoldNotifications" -> {
                HoldNotifier.set(this, call.argument<Boolean>("on") ?: false)
                result.success(null)
            }
            "holdNotificationsShown" -> result.success(HoldNotifier.canPop(this))
            "takeOpenHold" -> {
                result.success(openHold)
                openHold = null
            }
            "takeOpenDesktop" -> {
                result.success(openDesktop)
                openDesktop = false
            }
            "listApps" -> background(result) { listApps() }
            // On a thread of its own: over all apps it takes seconds, and [io] serves everything else.
            "userCaTrust" -> {
                val packages = call.argument<List<String>>("packages").orEmpty()
                Thread {
                    val found = packages.associateWith { UserCaTrust.of(this, it) }
                    main.post { result.success(found) }
                }.start()
            }
            "appIcon" -> background(result) { appIcon(call.argument<String>("package")!!) }
            "appLabel" -> background(result) { appLabel(call.argument<String>("package")!!) }
            "trustState" -> background(result) { CertInstaller.trustState(this, call.argument<ByteArray>("der")!!) }
            "saveFile" -> background(result) {
                CertInstaller.saveToDownloads(
                    this,
                    call.argument<String>("name")!!,
                    call.argument<ByteArray>("bytes")!!,
                )
            }
            "appVersion" -> background(result) {
                runCatching { packageManager.getPackageInfo(call.argument<String>("package")!!, 0).versionName }.getOrNull()
            }
            "phone" -> result.success(StepsReport.phone())
            "paintPicture" -> background(result) {
                StepsReport.paint(call.argument<ByteArray>("picture")!!, call.argument<List<Double>>("covers")!!)
            }
            "reportFile" -> background(result) { StepsReport.file(this, call.argument<String>("name")!!) }
            "saveReport" -> background(result) { StepsReport.save(this, call.argument<String>("path")!!) }
            "shareReport" -> {
                StepsReport.share(this, call.argument<String>("path")!!)
                result.success(null)
            }
            "pickFile" -> pickFile(result)
            "copyPickedFile" -> copyPickedFile(result)
            "openCertInstaller" -> {
                CertInstaller.openInstaller(this, call.argument<ByteArray>("der")!!, call.argument<String>("name")!!)
                result.success(null)
            }
            "caGuide" -> background(result) { CaGuide.of(this) }
            "openUserCertificates" -> {
                CaGuide.openUserCertificates(this)
                result.success(null)
            }
            "openApp" -> {
                val intent = packageManager.getLaunchIntentForPackage(call.argument<String>("package")!!)
                if (intent == null) {
                    result.success(false)
                } else {
                    intent.addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
                    // Not one of HttpSapsan's own screens: going to the app under test is when
                    // the floating window should appear, so ownScreen stays false.
                    openingApp = true
                    try {
                        super.startActivity(intent)
                    } finally {
                        openingApp = false
                    }
                    result.success(true)
                }
            }
            "setLanguage" -> {
                Texts.setLanguage(this, call.argument<String>("code") ?: "system")
                result.success(null)
            }
            "setTheme" -> {
                AppTheme.set(this, call.argument<String>("theme") ?: "system")
                result.success(null)
            }
            "setFloating" -> {
                floating = call.argument<Boolean>("enabled") ?: true
                updatePip()
                result.success(null)
            }
            "enterPip" -> result.success(ScreenFilmService.whole != true && enterPip())
            "toast" -> {
                toast?.cancel()
                toast = Toast.makeText(this, call.arguments as String, Toast.LENGTH_SHORT).also { it.show() }
                result.success(null)
            }
            "toBackground" -> {
                moveTaskToBack(true)
                result.success(null)
            }
            "setPipHasFlows" -> {
                val has = call.argument<Boolean>("has") ?: false
                if (has != pipHasFlows) {
                    pipHasFlows = has
                    updatePip()
                }
                result.success(null)
            }
            "setPipHeld" -> {
                val hid = call.argument<Number>("hid")?.toLong()
                if (hid != pipHeld) {
                    pipHeld = hid
                    updatePip()
                }
                result.success(null)
            }
            "pipAllowed" -> result.success(pipAllowed())
            "openPipSettings" -> {
                // The per-app picture-in-picture switch; falls back to the app's details page.
                val pip = Intent("android.settings.PICTURE_IN_PICTURE_SETTINGS", android.net.Uri.parse("package:$packageName"))
                val details = Intent(android.provider.Settings.ACTION_APPLICATION_DETAILS_SETTINGS, android.net.Uri.parse("package:$packageName"))
                runCatching { startActivity(pip) }.onFailure { startActivity(details) }
                result.success(null)
            }
            "notificationsAllowed" -> result.success(
                Build.VERSION.SDK_INT < 33 ||
                    checkSelfPermission(android.Manifest.permission.POST_NOTIFICATIONS) == PackageManager.PERMISSION_GRANTED,
            )
            "requestNotifications" -> {
                if (Build.VERSION.SDK_INT >= 33) {
                    ownScreen = true
                    requestPermissions(arrayOf(android.Manifest.permission.POST_NOTIFICATIONS), 42)
                }
                result.success(null)
            }
            "openUrl" -> {
                val intent = Intent(Intent.ACTION_VIEW, android.net.Uri.parse(call.argument<String>("url")))
                // Browsers are the apps that take any address. Asked for by this one, Android may
                // give it to the app of that site instead.
                if (call.argument<Boolean>("browser") == true) {
                    intent.selector = Intent(Intent.ACTION_VIEW, android.net.Uri.parse("https:")).addCategory(Intent.CATEGORY_BROWSABLE)
                }
                startActivity(intent)
                result.success(null)
            }
            else -> result.notImplemented()
        }
    }

    /** How opaque the floating window is; contrast_test.dart reads it. */
    private val pipAlpha = 0.92f

    /** Shrink to a picture-in-picture window when leaving the app during capture. */
    private var floating = true

    /**
     * Leaving the app shrinks it now. Not while the whole screen is filmed: the window would be in
     * the pictures, and what moves in it would pass for the app under test.
     */
    private fun floats() = floating && CaptureVpnService.running && ScreenFilmService.whole != true

    /** The request list has entries: only then does the window offer to clear it. */
    private var pipHasFlows = false

    /** The held request the window shows (the oldest), or null: its buttons come first. */
    private var pipHeld: Long? = null

    private fun pipParams(): PictureInPictureParams? {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.O) return null
        val builder = PictureInPictureParams.Builder().setAspectRatio(Rational(9, 16))
        // A held request first: let it through, drop it; then stop or resume capture. Without
        // one, stop or resume, then clear the list while there is something in it. Three at most,
        // the number most phones show.
        val held = pipHeld
        val run = if (CaptureVpnService.running) {
            pipAction("stop", R.drawable.ic_pip_stop, Texts.stop(this), 2)
        } else {
            pipAction("start", R.drawable.ic_pip_start, Texts.resume(this), 3)
        }
        builder.setActions(
            if (held != null) {
                listOf(
                    pipAction("forward:$held", R.drawable.ic_pip_forward, Texts.letThrough(this), 4),
                    pipAction("drop:$held", R.drawable.ic_pip_drop, Texts.drop(this), 5),
                    run,
                )
            } else {
                listOfNotNull(
                    run,
                    if (pipHasFlows) pipAction("clear", R.drawable.ic_pip_clear, Texts.clearList(this), 1) else null,
                )
            },
        )
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) {
            // Gesture navigation shrinks the app smoothly instead of after it has left.
            builder.setAutoEnterEnabled(floats() && !ownScreen)
            builder.setSeamlessResizeEnabled(false)
        }
        return builder.build()
    }

    /** Called when capture starts or stops, so auto-enter follows it. */
    private fun updatePip() {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) runCatching { setPictureInPictureParams(pipParams()!!) }
    }

    /** Picture-in-picture is on by default; the user can switch it off per app in Settings. */
    private fun pipAllowed(): Boolean {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.O) return false
        if (!packageManager.hasSystemFeature(PackageManager.FEATURE_PICTURE_IN_PICTURE)) return false
        val ops = getSystemService(android.app.AppOpsManager::class.java)
        val mode = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
            ops.unsafeCheckOpNoThrow(android.app.AppOpsManager.OPSTR_PICTURE_IN_PICTURE, android.os.Process.myUid(), packageName)
        } else {
            @Suppress("DEPRECATION")
            ops.checkOpNoThrow(android.app.AppOpsManager.OPSTR_PICTURE_IN_PICTURE, android.os.Process.myUid(), packageName)
        }
        return mode == android.app.AppOpsManager.MODE_ALLOWED
    }

    /**
     * Back out of the app before Android 16, where Flutter would finish the activity and lose the
     * screen's state while capture goes on: to the background, as Android 16 does by itself.
     */
    override fun popSystemNavigator(): Boolean {
        moveTaskToBack(true)
        return true
    }

    /** The last toast shown: a new one takes its place instead of waiting for it. */
    private var toast: Toast? = null

    private fun enterPip(): Boolean {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.O) return false
        if (!packageManager.hasSystemFeature(PackageManager.FEATURE_PICTURE_IN_PICTURE)) return false
        return runCatching { enterPictureInPictureMode(pipParams()!!) }.getOrDefault(false)
    }

    /**
     * True while HttpSapsan itself puts a screen over this one (VPN consent, certificate
     * installer, settings, a link, a permission prompt): leaving for it is no reason to float.
     */
    private var ownScreen = false

    /** An app under test is being opened: not a screen of HttpSapsan's own. */
    private var openingApp = false

    // Activity.startActivity ends up here too, whatever it was called on.
    override fun startActivityForResult(intent: Intent, requestCode: Int, options: Bundle?) {
        if (openingApp) return super.startActivityForResult(intent, requestCode, options)
        ownScreen = true
        // Auto-enter would float over that screen as well; onResume arms it again.
        updatePip()
        try {
            super.startActivityForResult(intent, requestCode, options)
        } catch (e: RuntimeException) {
            ownScreen = false
            updatePip()
            throw e
        }
    }

    override fun onPause() {
        super.onPause()
        // A screen that closes for a newer one says nothing of where that is.
        if (only?.get() !== this) return
        HoldNotifier.left()
        ScreenFilmService.covered = false
        // Switching to another app from the recent-apps screen gives no leave hint and no
        // auto-enter (that one follows the home gesture only): float here as well.
        if (floats() && !isInPictureInPictureMode && !isFinishing && !isChangingConfigurations && !ownScreen) {
            enterPip()
        }
    }

    override fun onResume() {
        super.onResume()
        HoldNotifier.appInFront = true
        ScreenFilmService.covered = !isInMultiWindowMode
        ownScreen = false
        // The activity may have been recreated while capture runs: refresh auto-enter every time.
        updatePip()
        root.verify()
    }

    override fun onMultiWindowModeChanged(isInMultiWindowMode: Boolean, newConfig: Configuration) {
        super.onMultiWindowModeChanged(isInMultiWindowMode, newConfig)
        if (only?.get() === this) ScreenFilmService.covered = HoldNotifier.appInFront && !isInMultiWindowMode
    }

    override fun onUserLeaveHint() {
        super.onUserLeaveHint()
        // Home gesture or button. Auto-enter covers Android 12+ when it is armed; this is the
        // fallback for every version, including when the launcher does not honour auto-enter. Not
        // for a screen the app itself opens (Settings): its own must be there on the way back.
        if (floats() && !isInPictureInPictureMode && !ownScreen) enterPip()
    }

    override fun onPictureInPictureModeChanged(isInPictureInPictureMode: Boolean, newConfig: Configuration) {
        super.onPictureInPictureModeChanged(isInPictureInPictureMode, newConfig)
        // See-through while it floats: what is under it shows only faintly, the text stays
        // readable. The whole window at once; see [onFlutterSurfaceViewCreated].
        window.attributes = window.attributes.apply { alpha = if (isInPictureInPictureMode) pipAlpha else 1f }
        channel?.invokeMethod("pipChanged", isInPictureInPictureMode)
    }

    // Android 12+: the floating window swiped to the screen's edge (stashed) stays paused like a
    // visible one, but nobody sees its countdown and buttons; the UI stops watching for holds then.
    override fun onPictureInPictureUiStateChanged(pipState: android.app.PictureInPictureUiState) {
        super.onPictureInPictureUiStateChanged(pipState)
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) channel?.invokeMethod("pipStashed", pipState.isStashed)
    }

    @Deprecated("Deprecated in Java")
    override fun onActivityResult(requestCode: Int, resultCode: Int, data: Intent?) {
        @Suppress("DEPRECATION")
        super.onActivityResult(requestCode, resultCode, data)
        if (requestCode == REQUEST_VPN) {
            pendingPrepare?.success(resultCode == RESULT_OK)
            pendingPrepare = null
        }
        if (requestCode == REQUEST_FILM) {
            val allowed = resultCode == RESULT_OK && data != null
            if (allowed) ScreenFilmService.start(this, resultCode, data!!)
            pendingFilm?.success(allowed)
            pendingFilm = null
        }
        if (requestCode == REQUEST_PICK_COPY) {
            val result = pendingCopy ?: return
            pendingCopy = null
            val uri = data?.data
            if (resultCode != RESULT_OK || uri == null) {
                result.success(null)
                return
            }
            io.execute {
                try {
                    val value = copyToMocks(uri)
                    main.post { result.success(value) }
                } catch (e: MockTooLarge) {
                    main.post { result.error("too_large", e.message, MOCK_FILE_LIMIT) }
                } catch (e: MocksFull) {
                    main.post { result.error("no_space", e.message, MOCK_DIR_LIMIT) }
                } catch (e: Throwable) {
                    main.post { result.error("failed", e.message ?: e.toString(), null) }
                }
            }
            return
        }
        if (requestCode == REQUEST_PICK) {
            val result = pendingPick ?: return
            pendingPick = null
            val uri = data?.data
            if (resultCode != RESULT_OK || uri == null) {
                result.success(null)
                return
            }
            io.execute {
                // OutOfMemoryError is not an Exception: it is caught too, so the call always ends.
                try {
                    val value = readPicked(uri)
                    main.post {
                        try {
                            result.success(value)
                        } catch (e: OutOfMemoryError) {
                            // The codec copies the bytes; nothing was sent when that failed.
                            result.error("failed", e.toString(), null)
                        }
                    }
                } catch (e: PickTooLarge) {
                    main.post { result.error("too_large", e.message, PICK_LIMIT) }
                } catch (e: Throwable) {
                    main.post { result.error("failed", e.message ?: e.toString(), null) }
                }
            }
        }
    }

    private class PickTooLarge : Exception("larger than $PICK_LIMIT bytes")
    private class MockTooLarge : Exception("larger than $MOCK_FILE_LIMIT bytes")
    private class MocksFull : Exception("mock body files take $MOCK_DIR_LIMIT bytes already")

    /**
     * The system file picker for a mock rule's body: the file is copied as a stream (never whole
     * in memory) into `filesDir/mocks/<id>`, where the core serves it from. Answers null when the
     * user backs out, otherwise name, mime, path, size and id; the core takes the file with
     * `mock_adopt_file(path)`. A copy nobody's rule refers to is deleted by the core in an hour.
     */
    private fun copyPickedFile(result: MethodChannel.Result) {
        pendingCopy?.success(null)
        val intent = Intent(Intent.ACTION_OPEN_DOCUMENT).apply {
            addCategory(Intent.CATEGORY_OPENABLE)
            type = "*/*"
        }
        pendingCopy = result
        try {
            @Suppress("DEPRECATION")
            startActivityForResult(intent, REQUEST_PICK_COPY)
        } catch (e: android.content.ActivityNotFoundException) {
            pendingCopy = null
            result.error("failed", e.message ?: e.toString(), null)
        }
    }

    private fun copyToMocks(uri: android.net.Uri): Map<String, Any?> {
        var name: String? = null
        var size = -1L
        contentResolver.query(
            uri,
            arrayOf(android.provider.OpenableColumns.DISPLAY_NAME, android.provider.OpenableColumns.SIZE),
            null, null, null,
        )?.use { c ->
            if (c.moveToFirst()) {
                val n = c.getColumnIndex(android.provider.OpenableColumns.DISPLAY_NAME)
                val s = c.getColumnIndex(android.provider.OpenableColumns.SIZE)
                if (n >= 0 && !c.isNull(n)) name = c.getString(n)
                if (s >= 0 && !c.isNull(s)) size = c.getLong(s)
            }
        }
        if (size > MOCK_FILE_LIMIT) throw MockTooLarge()
        val dir = java.io.File(filesDir, "mocks").apply { mkdirs() }
        val used = dir.listFiles()?.filter { it.isFile }?.sumOf { it.length() } ?: 0L
        if (used + maxOf(size, 0L) > MOCK_DIR_LIMIT) throw MocksFull()
        // The same form as the core's ids: 8 to 64 of A-Z a-z 0-9 _ -.
        val id = "m" + java.util.UUID.randomUUID().toString().replace("-", "")
        val part = java.io.File(dir, ".part-$id")
        val target = java.io.File(dir, id)
        try {
            val input = contentResolver.openInputStream(uri) ?: throw java.io.IOException("cannot open $uri")
            input.use { inp ->
                java.io.FileOutputStream(part).use { out ->
                    val buf = ByteArray(64 * 1024)
                    var total = 0L
                    while (true) {
                        val n = inp.read(buf)
                        if (n < 0) break
                        total += n
                        if (total > MOCK_FILE_LIMIT) throw MockTooLarge()
                        if (used + total > MOCK_DIR_LIMIT) throw MocksFull()
                        out.write(buf, 0, n)
                    }
                    out.fd.sync()
                }
            }
            if (!part.renameTo(target)) throw java.io.IOException("cannot move the copy into place")
        } catch (e: Throwable) {
            part.delete()
            throw e
        }
        return mapOf(
            "name" to (name ?: uri.lastPathSegment ?: "body"),
            "mime" to contentResolver.getType(uri),
            "path" to target.absolutePath,
            "size" to target.length(),
            "id" to id,
        )
    }

    /**
     * The system file picker (Storage Access Framework): the file is read through the Uri it
     * grants, so the app needs no storage permission. Answers null when the user backs out.
     */
    private fun pickFile(result: MethodChannel.Result) {
        // A picker still open from an earlier call (its screen was lost): that call ends empty.
        pendingPick?.success(null)
        val intent = Intent(Intent.ACTION_OPEN_DOCUMENT).apply {
            addCategory(Intent.CATEGORY_OPENABLE)
            type = "*/*"
        }
        pendingPick = result
        try {
            @Suppress("DEPRECATION")
            startActivityForResult(intent, REQUEST_PICK)
        } catch (e: android.content.ActivityNotFoundException) {
            pendingPick = null
            result.error("failed", e.message ?: e.toString(), null)
        }
    }

    /** The picked file: its name, its type and its bytes, at most [PICK_LIMIT] of them. */
    private fun readPicked(uri: android.net.Uri): Map<String, Any?> {
        var name: String? = null
        var size = -1L
        contentResolver.query(
            uri,
            arrayOf(android.provider.OpenableColumns.DISPLAY_NAME, android.provider.OpenableColumns.SIZE),
            null, null, null,
        )?.use { c ->
            if (c.moveToFirst()) {
                val n = c.getColumnIndex(android.provider.OpenableColumns.DISPLAY_NAME)
                val s = c.getColumnIndex(android.provider.OpenableColumns.SIZE)
                if (n >= 0 && !c.isNull(n)) name = c.getString(n)
                if (s >= 0 && !c.isNull(s)) size = c.getLong(s)
            }
        }
        if (size > PICK_LIMIT) throw PickTooLarge()
        val input = contentResolver.openInputStream(uri) ?: throw java.io.IOException("cannot open $uri")
        val bytes = input.use { readAll(it, size) }
        return mapOf(
            "name" to (name ?: uri.lastPathSegment ?: "file"),
            "mime" to contentResolver.getType(uri),
            "bytes" to bytes,
        )
    }

    /**
     * The stream's bytes. With the size the provider reported they go straight into an array of
     * that size (no second copy); the size may be missing or wrong, so the limit holds while
     * reading too.
     */
    private fun readAll(s: java.io.InputStream, size: Long): ByteArray {
        if (size in 0..PICK_LIMIT) {
            val arr = ByteArray(size.toInt())
            var off = 0
            while (off < arr.size) {
                val n = s.read(arr, off, arr.size - off)
                if (n < 0) return arr.copyOf(off)
                off += n
            }
            val next = s.read()
            if (next < 0) return arr
            // Longer than reported: the rest through a buffer.
            if (arr.size + 1L > PICK_LIMIT) throw PickTooLarge()
            val out = ByteArrayOutputStream(arr.size + 64 * 1024)
            out.write(arr)
            out.write(next)
            copyLimited(s, out, arr.size + 1L)
            return out.toByteArray()
        }
        val out = ByteArrayOutputStream(64 * 1024)
        copyLimited(s, out, 0)
        return out.toByteArray()
    }

    private fun copyLimited(s: java.io.InputStream, out: ByteArrayOutputStream, start: Long) {
        val buf = ByteArray(64 * 1024)
        var total = start
        while (true) {
            val n = s.read(buf)
            if (n < 0) break
            total += n
            if (total > PICK_LIMIT) throw PickTooLarge()
            out.write(buf, 0, n)
        }
    }

    /** Whether the current network can reach the IPv6 internet (global address and default route). */
    private fun hasGlobalIpv6(): Boolean {
        val cm = getSystemService(ConnectivityManager::class.java)
        val network = cm.activeNetwork ?: return false
        if (cm.getNetworkCapabilities(network)?.hasTransport(android.net.NetworkCapabilities.TRANSPORT_VPN) == true) return false
        val props = cm.getLinkProperties(network) ?: return false
        val address = props.linkAddresses.any {
            val a = it.address
            a is java.net.Inet6Address && !a.isLinkLocalAddress && !a.isSiteLocalAddress && !a.isLoopbackAddress &&
                (a.address[0].toInt() and 0xfe) != 0xfc
        }
        val route = props.routes.any { it.isDefaultRoute && it.destination.address is java.net.Inet6Address }
        return address && route
    }

    /**
     * The private DNS provider named in the system settings, or null. With one named, lookups go to
     * it encrypted, past the capture's DNS server; the "Automatic" mode falls back to that server.
     */
    private fun privateDns(): String? {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.P) return null
        val cm = getSystemService(ConnectivityManager::class.java)
        return cm.activeNetwork?.let { cm.getLinkProperties(it) }?.privateDnsServerName
    }

    /** First IPv4 DNS server of the current non-VPN network. */
    private fun systemDns(): String {
        val cm = getSystemService(ConnectivityManager::class.java)
        val network = cm.activeNetwork ?: return "1.1.1.1"
        val dns = cm.getLinkProperties(network)?.dnsServers.orEmpty()
        return dns.firstOrNull { it is Inet4Address && it.hostAddress != CaptureVpnService.FAKE_DNS }
            ?.hostAddress ?: "1.1.1.1"
    }

    private fun listApps(): List<Map<String, Any>> {
        val pm = packageManager
        @Suppress("DEPRECATION")
        val apps = pm.getInstalledApplications(PackageManager.GET_META_DATA)
        return apps.filter { it.packageName != packageName }.map {
            mapOf(
                "package" to it.packageName,
                "label" to pm.getApplicationLabel(it).toString(),
                "uid" to it.uid,
                "system" to ((it.flags and ApplicationInfo.FLAG_SYSTEM) != 0),
                "launchable" to (pm.getLaunchIntentForPackage(it.packageName) != null),
                "debuggable" to ((it.flags and ApplicationInfo.FLAG_DEBUGGABLE) != 0),
            )
        }.sortedBy { (it["label"] as String).lowercase() }
    }

    private fun appLabel(pkg: String): String? = runCatching {
        packageManager.getApplicationLabel(packageManager.getApplicationInfo(pkg, 0)).toString()
    }.getOrNull()

    private fun appIcon(pkg: String): ByteArray? = runCatching {
        val drawable = packageManager.getApplicationIcon(pkg)
        val size = 96
        val bitmap = Bitmap.createBitmap(size, size, Bitmap.Config.ARGB_8888)
        val canvas = Canvas(bitmap)
        drawable.setBounds(0, 0, size, size)
        drawable.draw(canvas)
        ByteArrayOutputStream().also { bitmap.compress(Bitmap.CompressFormat.PNG, 100, it) }.toByteArray()
    }.getOrNull()
}
