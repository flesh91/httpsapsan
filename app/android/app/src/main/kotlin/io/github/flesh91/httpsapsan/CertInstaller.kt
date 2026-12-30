package io.github.flesh91.httpsapsan

import android.content.ContentValues
import android.content.Context
import android.content.Intent
import android.os.Build
import android.os.Environment
import android.provider.MediaStore
import android.provider.Settings
import android.webkit.MimeTypeMap
import android.security.KeyChain
import java.io.ByteArrayInputStream
import java.io.File
import java.io.OutputStream
import java.security.KeyStore
import java.security.cert.CertificateFactory
import java.security.cert.X509Certificate

/** Where the HttpSapsan CA is trusted, and installing it by hand (with root: SystemCa). */
object CertInstaller {

    /** The certificate transparency logs that Android 17 checks certificates against, for every app to read. */
    private const val LOG_LIST = "/data/misc/keychain/ct/v3/current/log_list.ctfb"

    /** The phone checks for transparency logs and does not know ours (core/src/ct.rs). */
    private fun logsMissing(context: Context): Boolean = runCatching {
        if (Build.VERSION.SDK_INT < 37) return false
        val known = File(LOG_LIST).readBytes().toString(Charsets.ISO_8859_1)
        val ours = File(context.filesDir, "ca/ct-logs.txt").readLines().map { it.substringBefore(' ') }
        ours.any { it !in known }
    }.getOrDefault(false)

    /**
     * Where the CA is trusted right now: "user", "system", both or neither; and "logsMissing",
     * when apps built for Android 17 refuse it even from the system store.
     */
    fun trustState(context: Context, der: ByteArray): Map<String, Boolean> {
        val ours = CertificateFactory.getInstance("X.509")
            .generateCertificate(ByteArrayInputStream(der)) as X509Certificate
        var user = false
        var system = false
        runCatching {
            val store = KeyStore.getInstance("AndroidCAStore").apply { load(null) }
            for (alias in store.aliases()) {
                val cert = store.getCertificate(alias) as? X509Certificate ?: continue
                if (cert == ours) {
                    if (alias.startsWith("user:")) user = true
                    if (alias.startsWith("system:")) system = true
                }
            }
        }
        return mapOf("user" to user, "system" to system, "logsMissing" to logsMissing(context))
    }

    /**
     * Saves a file to Downloads/HttpSapsan; returns a path to show the user. The type comes from the
     * name: with any other the system adds the type's extension to it ("flow-1.har.json").
     */
    fun saveToDownloads(context: Context, name: String, bytes: ByteArray): String = saveToDownloads(context, name) { it.write(bytes) }

    fun saveToDownloads(context: Context, name: String, write: (OutputStream) -> Unit): String {
        val type = MimeTypeMap.getSingleton().getMimeTypeFromExtension(name.substringAfterLast('.', "").lowercase())
        val resolver = context.contentResolver
        val values = ContentValues().apply {
            put(MediaStore.Downloads.DISPLAY_NAME, name)
            put(MediaStore.Downloads.MIME_TYPE, type ?: "application/octet-stream")
            put(MediaStore.Downloads.RELATIVE_PATH, Environment.DIRECTORY_DOWNLOADS + "/HttpSapsan")
        }
        val uri = resolver.insert(MediaStore.Downloads.EXTERNAL_CONTENT_URI, values)
            ?: error("cannot create $name in Downloads")
        resolver.openOutputStream(uri)!!.use(write)
        // Another file of this name was there already: "flow-1 (1).har".
        val saved = resolver.query(uri, arrayOf(MediaStore.Downloads.DISPLAY_NAME), null, null, null)?.use { if (it.moveToFirst()) it.getString(0) else null }
        return "Download/HttpSapsan/${saved ?: name}"
    }

    /**
     * Opens the place where the user installs a CA certificate. Before Android 11 the system
     * installer can take the certificate directly; since then it has to be picked in Settings.
     */
    fun openInstaller(context: Context, der: ByteArray, name: String) {
        val intent = if (Build.VERSION.SDK_INT < Build.VERSION_CODES.R) {
            KeyChain.createInstallIntent().apply {
                putExtra(KeyChain.EXTRA_CERTIFICATE, der)
                putExtra(KeyChain.EXTRA_NAME, name)
            }
        } else {
            Intent(Settings.ACTION_SECURITY_SETTINGS)
        }
        context.startActivity(intent.addFlags(Intent.FLAG_ACTIVITY_NEW_TASK))
    }
}
