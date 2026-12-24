package io.github.flesh91.httpsapsan

import android.content.Context
import android.os.Handler
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel
import java.util.concurrent.ExecutorService

/** The Play build has no root features: this stands in for the class of the builds with root. */
@Suppress("UNUSED_PARAMETER")
class RootFeatures(context: Context, io: ExecutorService, main: Handler, channel: () -> MethodChannel?) {
    companion object {
        fun neutral(text: String): String = text
        fun granted(context: Context): Boolean = false
    }

    fun onCall(call: MethodCall, result: MethodChannel.Result): Boolean = false
    fun verify() = Unit
}
