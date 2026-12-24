package com.zaralioglu.obtik

import android.app.Activity
import android.content.Intent
import android.net.Uri
import android.os.Build
import android.provider.Settings
import androidx.core.content.FileProvider
import androidx.core.content.pm.PackageInfoCompat
import io.flutter.plugin.common.BinaryMessenger
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel
import java.io.File

/**
 * Uygulama içi (In-App) APK güncelleme yerel Android köprüsü.
 *
 * - Android DownloadManager veya harici tarayıcı KULLANMAZ.
 * - APK dosyaları yalnızca `cacheDir/updates/` altında doğrulanır ve
 *   `FileProvider` (`${applicationId}.fileprovider`) üzerinden yerel paket yükleyiciye iletilir.
 */
class AppUpdateBridge(
    private val activity: Activity,
    messenger: BinaryMessenger
) : MethodChannel.MethodCallHandler {

    companion object {
        const val CHANNEL_NAME = "com.zaralioglu.obtik/app_update"
        const val UPDATES_SUBDIR = "updates"
    }

    private val channel = MethodChannel(messenger, CHANNEL_NAME)

    init {
        channel.setMethodCallHandler(this)
    }

    override fun onMethodCall(call: MethodCall, result: MethodChannel.Result) {
        when (call.method) {
            "getInstalledAppVersion" -> handleGetInstalledAppVersion(result)
            "getUpdateCacheDir" -> handleGetUpdateCacheDir(result)
            "canRequestPackageInstalls" -> handleCanRequestPackageInstalls(result)
            "openUnknownSourcesSettings" -> handleOpenUnknownSourcesSettings(result)
            "installApk" -> {
                val filePath = call.argument<String>("filePath")
                handleInstallApk(filePath, result)
            }
            else -> result.notImplemented()
        }
    }

    private fun handleGetInstalledAppVersion(result: MethodChannel.Result) {
        try {
            val pm = activity.packageManager
            val pkgInfo = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
                pm.getPackageInfo(
                    activity.packageName,
                    android.content.pm.PackageManager.PackageInfoFlags.of(0)
                )
            } else {
                @Suppress("DEPRECATION")
                pm.getPackageInfo(activity.packageName, 0)
            }
            val versionName = pkgInfo.versionName ?: "1.0.0"
            val versionCode = PackageInfoCompat.getLongVersionCode(pkgInfo).toInt()
            result.success(
                mapOf(
                    "versionName" to versionName,
                    "versionCode" to versionCode
                )
            )
        } catch (e: Exception) {
            result.error("VERSION_READ_ERROR", e.message, null)
        }
    }

    private fun handleGetUpdateCacheDir(result: MethodChannel.Result) {
        try {
            val dir = File(activity.cacheDir, UPDATES_SUBDIR)
            if (!dir.exists()) {
                dir.mkdirs()
            }
            result.success(dir.absolutePath)
        } catch (e: Exception) {
            result.error("CACHE_DIR_ERROR", e.message, null)
        }
    }

    private fun handleCanRequestPackageInstalls(result: MethodChannel.Result) {
        try {
            val allowed = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
                activity.packageManager.canRequestPackageInstalls()
            } else {
                true
            }
            result.success(allowed)
        } catch (e: Exception) {
            result.error("INSTALL_PERM_CHECK_ERROR", e.message, null)
        }
    }

    private fun handleOpenUnknownSourcesSettings(result: MethodChannel.Result) {
        try {
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
                val intent = Intent(
                    Settings.ACTION_MANAGE_UNKNOWN_APP_SOURCES,
                    Uri.parse("package:${activity.packageName}")
                ).apply {
                    addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
                }
                activity.startActivity(intent)
            }
            result.success(true)
        } catch (e: Exception) {
            result.error("OPEN_SETTINGS_ERROR", e.message, null)
        }
    }

    private fun handleInstallApk(filePath: String?, result: MethodChannel.Result) {
        if (filePath.isNullOrBlank()) {
            result.error("INVALID_PATH", "APK dosya yolu boş olamaz.", null)
            return
        }
        try {
            val updatesRoot = File(activity.cacheDir, UPDATES_SUBDIR).canonicalFile
            val targetFile = File(filePath).canonicalFile
            if (!targetFile.path.startsWith(updatesRoot.path + File.separator)) {
                result.error(
                    "SECURITY_PATH_DENIED",
                    "Yalnızca uygulama önbellek dizinindeki (cacheDir/updates) APK dosyaları kurulabilir.",
                    null
                )
                return
            }
            if (!targetFile.exists() || targetFile.length() <= 0L) {
                result.error("APK_NOT_FOUND", "İndirilen APK dosyası bulunamadı veya boş.", null)
                return
            }
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O &&
                !activity.packageManager.canRequestPackageInstalls()
            ) {
                result.error(
                    "INSTALL_PERMISSION_REQUIRED",
                    "Bilinmeyen uygulamalardan kurulum izni gerekli.",
                    null
                )
                return
            }

            val authority = "${activity.packageName}.fileprovider"
            val contentUri = FileProvider.getUriForFile(activity, authority, targetFile)
            val installIntent = Intent(Intent.ACTION_VIEW).apply {
                setDataAndType(contentUri, "application/vnd.android.package-archive")
                addFlags(Intent.FLAG_GRANT_READ_URI_PERMISSION)
                addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
            }
            activity.startActivity(installIntent)
            result.success(true)
        } catch (e: Exception) {
            result.error("INSTALL_LAUNCH_ERROR", e.message, null)
        }
    }

    fun dispose() {
        channel.setMethodCallHandler(null)
    }
}
