package io.github.flesh91.httpsapsan

import android.content.pm.ApplicationInfo
import android.os.Build
import java.io.File
import java.util.zip.ZipFile

/** What an app's APKs hold. */
internal object AppFiles {
    /** Whether [app] ships the native library [name], for an ABI of this phone. */
    fun hasLibrary(app: ApplicationInfo, name: String): Boolean {
        if (app.nativeLibraryDir?.let { File(it, name).exists() } == true) return true
        return (listOf(app.sourceDir) + app.splitSourceDirs.orEmpty()).filterNotNull().any { apk ->
            runCatching {
                ZipFile(apk).use { zip -> Build.SUPPORTED_ABIS.any { zip.getEntry("lib/$it/$name") != null } }
            }.getOrDefault(false)
        }
    }
}
