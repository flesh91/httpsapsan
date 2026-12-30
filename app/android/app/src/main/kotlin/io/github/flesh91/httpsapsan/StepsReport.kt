package io.github.flesh91.httpsapsan

import android.app.Activity
import android.content.ClipData
import android.content.Context
import android.content.Intent
import android.graphics.BitmapFactory
import android.graphics.Canvas
import android.graphics.Color
import android.graphics.Paint
import android.os.Build
import androidx.core.content.FileProvider
import java.io.File
import kotlin.math.ceil
import kotlin.math.floor

/**
 * The report of the steps (`report.rs`): its pictures are painted over here, and the file the core
 * wrote is saved or given to an app the user picks. It is sent nowhere by itself.
 */
object StepsReport {
    private fun folder(context: Context) = File(context.cacheDir, "report")

    /** Where the core is to write a report called [name]. The one before is gone. */
    fun file(context: Context, name: String): String {
        clear(context)
        return File(folder(context).apply { mkdirs() }, name).path
    }

    /** One that was shared stays until then: it is not known when the other app has read it. */
    fun clear(context: Context) {
        folder(context).deleteRecursively()
    }

    /** Moves the report to Downloads and says where it is. */
    fun save(context: Context, path: String): String {
        val file = File(path)
        val saved = CertInstaller.saveToDownloads(context, file.name) { out -> file.inputStream().use { it.copyTo(out) } }
        file.delete()
        return saved
    }

    fun share(activity: Activity, path: String) {
        val uri = FileProvider.getUriForFile(activity, activity.packageName + ".report", File(path))
        val send = Intent(Intent.ACTION_SEND)
            .setType("text/html")
            .putExtra(Intent.EXTRA_STREAM, uri)
            .addFlags(Intent.FLAG_GRANT_READ_URI_PERMISSION)
        send.clipData = ClipData.newRawUri(null, uri)
        activity.startActivity(Intent.createChooser(send, null))
    }

    /**
     * [picture] with black in place of [covers]: the pixels themselves, nothing is left under it.
     * Four numbers for each: left, top, right, bottom, from 0 to 1.
     */
    fun paint(picture: ByteArray, covers: List<Double>): ByteArray {
        val options = BitmapFactory.Options().apply { inMutable = true }
        val bitmap = BitmapFactory.decodeByteArray(picture, 0, picture.size, options) ?: error("not a picture")
        val canvas = Canvas(bitmap)
        val black = Paint().apply { color = Color.BLACK }
        for ((left, top, right, bottom) in covers.chunked(4)) {
            canvas.drawRect(
                floor(left * bitmap.width).toFloat(), floor(top * bitmap.height).toFloat(),
                ceil(right * bitmap.width).toFloat(), ceil(bottom * bitmap.height).toFloat(), black,
            )
        }
        return ScreenFilmService.pack(bitmap).also { bitmap.recycle() }
    }

    /** "Samsung SM-A266B, Android 16". Not the name its owner gave it. */
    fun phone(): String {
        val maker = Build.MANUFACTURER.replaceFirstChar(Char::uppercase)
        val model = if (Build.MODEL.startsWith(maker, ignoreCase = true)) Build.MODEL else "$maker ${Build.MODEL}"
        return "$model, Android ${Build.VERSION.RELEASE}"
    }
}
