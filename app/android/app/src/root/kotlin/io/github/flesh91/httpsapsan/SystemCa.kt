package io.github.flesh91.httpsapsan

import android.content.Context
import java.io.ByteArrayOutputStream
import java.io.File
import java.util.concurrent.TimeUnit
import java.util.zip.ZipEntry
import java.util.zip.ZipOutputStream

/** The HttpSapsan CA in the system store, with root; and [runSu], which everything with root uses. */
object SystemCa {
    private const val CT_LOGS = "ct-logs.txt"

    /**
     * Copies the root scripts from the APK assets to a folder su can read. Opening the folders to
     * su only once root was granted: without it nothing would read them.
     */
    private fun scripts(context: Context): File {
        RootAccess.require(context)
        val dir = File(context.cacheDir, "root").apply { mkdirs() }
        for (name in listOf("ca-common.sh", "ca-install.sh", "ca-remove.sh", "ct-list.awk")) {
            File(dir, name).apply {
                writeBytes(context.assets.open(name).use { it.readBytes() })
                setReadable(true, false)
            }
        }
        dir.setExecutable(true, false)
        context.cacheDir.setExecutable(true, false)
        return dir
    }

    /**
     * Adds the CA to the system store until the next reboot, without a reboot: a merged copy of
     * the store is bind-mounted over the system and APEX locations in init, zygote and every
     * running app's mount namespace, then checked from zygote's view and rolled back if broken.
     * Also adds it to the user store, which Chrome needs, and the phone's own transparency logs to
     * the list apps built for Android 17 check certificates against.
     */
    fun installSystemNow(context: Context, pem: String, hash: String): String {
        val dir = scripts(context)
        val cert = File(dir, "$hash.0").apply {
            writeText(pem)
            setReadable(true, false)
        }
        // Public keys only; next to the scripts, as su has no business in the app's files.
        val logs = File(dir, CT_LOGS).apply {
            writeText(transparencyLogs(context))
            setReadable(true, false)
        }
        val (code, out) = runSu("sh '${dir.absolutePath}/ca-install.sh' '${dir.absolutePath}' '${cert.absolutePath}' '${logs.absolutePath}'", 90)
        if (code != 0) error("root script failed ($code): $out")
        return out
    }

    /** What the core wrote about the logs of this phone (core/src/ct.rs): ids, public keys, names. */
    private fun transparencyLogs(context: Context): String =
        File(context.filesDir, "ca/$CT_LOGS").takeIf { it.exists() }?.readText() ?: ""

    /** Takes the CA out of the system store (every namespace) and the user store. */
    fun removeSystem(context: Context, hash: String): String {
        val dir = scripts(context)
        val (code, out) = runSu("sh '${dir.absolutePath}/ca-remove.sh' '${dir.absolutePath}' '$hash.0'", 90)
        if (code != 0) error("root script failed ($code): $out")
        return out
    }

    /** Builds a Magisk/KernelSU/APatch module that installs the CA on every boot. */
    fun buildModule(context: Context, pem: String, hash: String): ByteArray {
        val bytes = ByteArrayOutputStream()
        ZipOutputStream(bytes).use { zip ->
            fun put(name: String, text: String) {
                zip.putNextEntry(ZipEntry(name))
                zip.write(text.toByteArray())
                zip.closeEntry()
            }
            put("META-INF/com/google/android/update-binary", MAGISK_INSTALLER)
            put("META-INF/com/google/android/updater-script", "#MAGISK\n")
            put("module.prop", """
                id=httpsapsan-ca
                name=HttpSapsan CA
                version=v2
                versionCode=2
                author=HttpSapsan
                description=Adds the HttpSapsan CA ($hash) to the system certificate store, including the Android 14+ APEX store.
            """.trimIndent() + "\n")
            put("system/etc/security/cacerts/$hash.0", pem)
            for (name in listOf("ca-common.sh", "ca-install.sh", "ct-list.awk")) {
                put(name, context.assets.open(name).use { String(it.readBytes()) })
            }
            put(CT_LOGS, transparencyLogs(context))
            put("service.sh", """
                #!/system/bin/sh
                MODDIR=${'$'}{0%/*}
                # Android 14+ reads CAs from the conscrypt APEX, which the /system overlay does not reach.
                [ -d /apex/com.android.conscrypt/cacerts ] || exit 0
                until [ "${'$'}(getprop sys.boot_completed)" = 1 ]; do sleep 2; done
                # Root managers run this with their BusyBox, whose ps does not list what the script asks for.
                PATH=/system/bin:${'$'}PATH
                export PATH
                /system/bin/sh "${'$'}MODDIR/ca-install.sh" "${'$'}MODDIR" "${'$'}MODDIR/system/etc/security/cacerts/$hash.0" "${'$'}MODDIR/$CT_LOGS" > /data/local/tmp/httpsapsan-ca.log 2>&1
            """.trimIndent() + "\n")
        }
        return bytes.toByteArray()
    }

    fun runSu(command: String, timeoutSec: Long): Pair<Int, String> = try {
        val process = ProcessBuilder("su", "-c", command).redirectErrorStream(true).start()
        val output = StringBuilder()
        val reader = Thread { output.append(process.inputStream.bufferedReader().readText()) }
        reader.start()
        if (!process.waitFor(timeoutSec, TimeUnit.SECONDS)) {
            process.destroy()
            -2 to "timeout"
        } else {
            reader.join(1000)
            process.exitValue() to output.toString()
        }
    } catch (e: Exception) {
        -1 to (e.message ?: "su not available")
    }

    /** The installer every Magisk module carries: module_installer.sh of Magisk (GPL-3.0), shortened. */
    private const val MAGISK_INSTALLER = """#!/sbin/sh
umask 022
OUTFD=${'$'}2
ZIPFILE=${'$'}3
ui_print() { echo "${'$'}1"; }
mount /data 2>/dev/null
if [ ! -f /data/adb/magisk/util_functions.sh ]; then
  ui_print "Install this module from the Magisk, KernelSU or APatch app."
  exit 1
fi
. /data/adb/magisk/util_functions.sh
install_module
exit 0
"""
}
