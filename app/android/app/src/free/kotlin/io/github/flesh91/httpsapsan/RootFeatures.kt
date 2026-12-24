package io.github.flesh91.httpsapsan

import android.content.Context
import android.os.Handler
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel
import java.util.concurrent.ExecutorService

/** The free build uses root for one thing: its certificate in the system store. */
class RootFeatures(context: Context, io: ExecutorService, main: Handler, channel: () -> MethodChannel?) {
    companion object {
        fun neutral(text: String): String = text
        fun granted(context: Context): Boolean = RootAccess.granted(context)
    }

    private val calls = RootCalls(context, io, main, channel)

    fun onCall(call: MethodCall, result: MethodChannel.Result): Boolean = calls.onCall(call, result)
    fun verify() = calls.verify()
}
