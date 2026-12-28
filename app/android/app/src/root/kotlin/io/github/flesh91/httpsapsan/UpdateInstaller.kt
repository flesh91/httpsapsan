package io.github.flesh91.httpsapsan

import android.content.Context
import android.content.Intent
import android.content.pm.PackageManager
import android.content.pm.PackageManager.GET_SIGNING_CERTIFICATES
import android.content.pm.Signature
import androidx.core.content.FileProvider
import java.io.File

/**
 * Hands the downloaded APK of a new version to Android's own installer, which asks the user and puts
 * it over this app with the data kept. Not in the build for Google Play: the store does it there.
 */
object UpdateInstaller {
    /**
     * Looks into [path] first and opens the installer; else what is wrong: "not_for_this" (it asks for a
     * later Android, or is no later version) or "other_key".
     */
    fun open(context: Context, path: String): String? {
        val pm = context.packageManager
        val new = pm.getPackageArchiveInfo(path, GET_SIGNING_CERTIFICATES) ?: return "not_for_this"
        val own = pm.getPackageInfo(context.packageName, GET_SIGNING_CERTIFICATES)
        if (new.packageName != own.packageName || new.longVersionCode <= own.longVersionCode) return "not_for_this"
        // Android refuses another key, too, but says only that the app was not installed. Some versions
        // of it tell no key of a file: then it is left to the installer.
        val signers = new.signingInfo?.let { if (it.hasMultipleSigners()) it.apkContentsSigners else it.signingCertificateHistory }
        // A new key that names the old one as its own goes over it, hence the history.
        if (!signers.isNullOrEmpty() && !keys(signers).containsAll(keys(own.signingInfo?.apkContentsSigners))) return "other_key"
        val uri = FileProvider.getUriForFile(context, "${context.packageName}.update", File(path))
        val intent = Intent(Intent.ACTION_VIEW)
            .setDataAndType(uri, "application/vnd.android.package-archive")
            .addFlags(Intent.FLAG_GRANT_READ_URI_PERMISSION)
        // Straight to the installer: other apps offer to open an APK, too.
        pm.queryIntentActivities(intent, 0).map { it.activityInfo.packageName }
            .firstOrNull { pm.checkPermission("android.permission.INSTALL_PACKAGES", it) == PackageManager.PERMISSION_GRANTED }
            ?.let(intent::setPackage)
        context.startActivity(intent)
        return null
    }

    private fun keys(signers: Array<Signature>?): Set<String> = signers.orEmpty().map { it.toCharsString() }.toSet()
}
