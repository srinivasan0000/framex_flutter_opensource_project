package com.stardust.framex

import android.app.AppOpsManager
import android.content.Context
import android.content.Intent
import android.content.pm.ApplicationInfo
import android.content.pm.PackageInfo
import android.content.pm.PackageManager
import android.os.Build
import android.os.Process
import android.os.storage.StorageManager
import android.provider.Settings
import java.io.File

// Queries application package lists, installation metrics, and usage statistics.
class AppMetadataScanner(private val context: Context) {

    val pm: PackageManager
        get() = context.packageManager

    fun getInstalledApps(includeSystem: Boolean): List<Map<String, Any?>> {
        val flags = PackageManager.GET_META_DATA
        val packages: List<PackageInfo> =
                if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
                    pm.getInstalledPackages(PackageManager.PackageInfoFlags.of(flags.toLong()))
                } else {
                    @Suppress("DEPRECATION") pm.getInstalledPackages(flags)
                }

        val result = ArrayList<Map<String, Any?>>(packages.size)
        for (info in packages) {
            val appInfo = info.applicationInfo ?: continue
            val isSystem = isSystemApp(appInfo)
            if (!includeSystem && isSystem) continue
            result.add(buildAppMap(info, appInfo, isSystem))
        }
        return result
    }

    private fun buildAppMap(
            info: PackageInfo,
            appInfo: ApplicationInfo,
            isSystem: Boolean,
    ): Map<String, Any?> {
        val versionCode: Long =
                if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.P) {
                    info.longVersionCode
                } else {
                    @Suppress("DEPRECATION") info.versionCode.toLong()
                }
        return mapOf(
                "packageName" to info.packageName,
                "appName" to pm.getApplicationLabel(appInfo).toString(),
                "versionName" to (info.versionName ?: ""),
                "versionCode" to versionCode,
                "isSystemApp" to isSystem,
                "apkPath" to appInfo.sourceDir,
                "apkSizeBytes" to computeApkSize(appInfo),
                "firstInstallTime" to info.firstInstallTime,
                "lastUpdateTime" to info.lastUpdateTime,
                "minSdk" to
                        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.N) appInfo.minSdkVersion
                        else null,
                "targetSdk" to appInfo.targetSdkVersion,
                "hasSplits" to (!appInfo.splitSourceDirs.isNullOrEmpty()),
        )
    }

    fun computeApkSize(appInfo: ApplicationInfo): Long {
        var total = 0L
        appInfo.sourceDir?.let { total += fileLength(it) }
        appInfo.splitSourceDirs?.forEach { total += fileLength(it) }
        return total
    }

    private fun fileLength(path: String): Long =
            try {
                File(path).length()
            } catch (_: Exception) {
                0L
            }

    fun isSystemApp(appInfo: ApplicationInfo): Boolean {
        val mask = ApplicationInfo.FLAG_SYSTEM or ApplicationInfo.FLAG_UPDATED_SYSTEM_APP
        return (appInfo.flags and mask) != 0
    }

    fun hasUsageAccess(): Boolean {
        val appOps = context.getSystemService(Context.APP_OPS_SERVICE) as? AppOpsManager
                ?: return false
        val mode =
                if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
                    appOps.unsafeCheckOpNoThrow(
                            AppOpsManager.OPSTR_GET_USAGE_STATS,
                            Process.myUid(),
                            context.packageName,
                    )
                } else {
                    @Suppress("DEPRECATION")
                    appOps.checkOpNoThrow(
                            AppOpsManager.OPSTR_GET_USAGE_STATS,
                            Process.myUid(),
                            context.packageName,
                    )
                }
        return mode == AppOpsManager.MODE_ALLOWED
    }

    fun openUsageAccessSettings() {
        val intent = Intent(Settings.ACTION_USAGE_ACCESS_SETTINGS).apply {
            addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
        }
        context.startActivity(intent)
    }

    fun getStorageInfo(packageName: String): Map<String, Any?>? {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.O) return null
        if (!hasUsageAccess()) return null
        return try {
            val storageStatsManager =
                    context.getSystemService(Context.STORAGE_STATS_SERVICE)
                            as android.app.usage.StorageStatsManager
            val appInfo = applicationInfo(packageName) ?: return null
            val uuid = appInfo.storageUuid ?: StorageManager.UUID_DEFAULT
            val stats =
                    storageStatsManager.queryStatsForPackage(
                            uuid,
                            packageName,
                            android.os.Process.myUserHandle(),
                    )
            mapOf(
                    "appBytes" to stats.appBytes,
                    "dataBytes" to stats.dataBytes,
                    "cacheBytes" to stats.cacheBytes,
                    "totalBytes" to (stats.appBytes + stats.dataBytes),
            )
        } catch (_: Exception) {
            null
        }
    }

    fun applicationInfo(packageName: String): ApplicationInfo? =
            try {
                if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
                    pm.getApplicationInfo(packageName, PackageManager.ApplicationInfoFlags.of(0))
                } else {
                    @Suppress("DEPRECATION") pm.getApplicationInfo(packageName, 0)
                }
            } catch (_: PackageManager.NameNotFoundException) {
                null
            }

    fun packageInfo(packageName: String, flags: Int): PackageInfo =
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
                pm.getPackageInfo(packageName, PackageManager.PackageInfoFlags.of(flags.toLong()))
            } else {
                @Suppress("DEPRECATION") pm.getPackageInfo(packageName, flags)
            }
}
