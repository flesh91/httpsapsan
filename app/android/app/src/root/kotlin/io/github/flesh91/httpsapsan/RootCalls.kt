package io.github.flesh91.httpsapsan

import android.content.Context
import android.os.Handler
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel
import java.util.concurrent.ExecutorService

/**
 * The root access itself, the CA in the system store and the app's own updates: what the builds
 * outside Google Play share.
 * Their RootFeatures answer from here.
 */
class RootCalls(
    private val context: Context,
    private val io: ExecutorService,
    private val main: Handler,
    private val channel: () -> MethodChannel?,
    /** Channel methods that run su besides those here. */
    more: Set<String> = emptySet(),
    /** Error text for the UI. */
    private val neutral: (String) -> String = { it },
) {
    /** Methods that run su: answered with root_unavailable until root is granted. */
    private val rootMethods = more + setOf("installSystemCa", "removeSystemCa")

    /** Answers [call] if it is about root; false leaves it to the caller. */
    fun onCall(call: MethodCall, result: MethodChannel.Result): Boolean {
        if (call.method in rootMethods && !RootAccess.granted(context)) {
            // Nothing here may run su (or open files to it) before the user granted root.
            result.error("root_unavailable", "root access was not granted", RootAccess.state(context))
            return true
        }
        when (call.method) {
            "rootState" -> background(result) { RootAccess.state(context) }
            "requestRoot" -> background(result) { RootAccess.request(context) }
            "installSystemCa" -> rootBackground(result) {
                SystemCa.installSystemNow(context, call.argument<String>("pem")!!, call.argument<String>("hash")!!)
            }
            "removeSystemCa" -> rootBackground(result) {
                SystemCa.removeSystem(context, call.argument<String>("hash")!!)
            }
            "buildModule" -> background(result) {
                val zip = SystemCa.buildModule(context, call.argument<String>("pem")!!, call.argument<String>("hash")!!)
                CertInstaller.saveToDownloads(context, "httpsapsan-ca-module.zip", zip)
            }
            // Needs no root, but is for the same builds.
            "installUpdate" -> background(result) { UpdateInstaller.open(context, call.argument<String>("path")!!) }
            else -> return false
        }
        return true
    }

    /** Checks a kept root grant again, at most every few minutes; tells Dart when it is gone. */
    fun verify() {
        if (RootAccess.state(context) != RootAccess.GRANTED) return
        io.execute {
            val state = RootAccess.verify(context)
            if (state != RootAccess.GRANTED) main.post { channel()?.invokeMethod("rootChanged", state) }
        }
    }

    fun background(result: MethodChannel.Result, block: () -> Any?) {
        io.execute {
            try {
                val value = block()
                main.post { result.success(value) }
            } catch (e: Exception) {
                main.post { result.error("failed", neutral(e.message ?: e.toString()), null) }
            }
        }
    }

    /**
     * [background] for a method that runs su. When it fails, the kept grant is checked again
     * (no prompt: the root manager remembers it): if su no longer answers, the state goes down
     * and the call ends with root_unavailable, so the app stops offering what needs root.
     */
    fun rootBackground(result: MethodChannel.Result, block: () -> Any?) {
        io.execute {
            try {
                val value = block()
                main.post { result.success(value) }
            } catch (e: Exception) {
                val message = neutral(e.message ?: e.toString())
                val state = RootAccess.verify(context, force = true)
                main.post {
                    if (state == RootAccess.GRANTED) {
                        result.error("failed", message, null)
                    } else {
                        channel()?.invokeMethod("rootChanged", state)
                        result.error("root_unavailable", message, state)
                    }
                }
            }
        }
    }
}
