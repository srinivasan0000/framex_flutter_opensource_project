package com.stardust.framex

import android.content.Context

/**
 * Native scanner that delegates package reading, evidence extraction, and APK operations
 * to dedicated helper components. This class acts as a unified facade for MainActivity.
 */
class AppScanner(context: Context) {

    private val metadataScanner = AppMetadataScanner(context)
    private val evidenceExtractor = AppEvidenceExtractor(context, metadataScanner)
    private val operationsHandler = AppOperationsHandler(context, metadataScanner, evidenceExtractor)

    fun getInstalledApps(includeSystem: Boolean): List<Map<String, Any?>> {
        return metadataScanner.getInstalledApps(includeSystem)
    }

    fun scanEvidence(
            packageName: String,
            forceFullScan: Boolean = false,
            customLibs: List<String>? = null,
            customMarkers: List<String>? = null,
            customComponents: List<String>? = null,
            customDexPrefixes: List<String>? = null
    ): Map<String, Any?> {
        return evidenceExtractor.scanEvidence(
                packageName,
                forceFullScan,
                customLibs,
                customMarkers,
                customComponents,
                customDexPrefixes
        )
    }

    fun getAppIcon(packageName: String): ByteArray? {
        return evidenceExtractor.getAppIcon(packageName)
    }

    fun hasUsageAccess(): Boolean {
        return metadataScanner.hasUsageAccess()
    }

    fun openUsageAccessSettings() {
        metadataScanner.openUsageAccessSettings()
    }

    fun shareApk(packageName: String) {
        operationsHandler.shareApk(packageName)
    }

    fun getStorageInfo(packageName: String): Map<String, Any?>? {
        return metadataScanner.getStorageInfo(packageName)
    }

    fun getManifestSummary(packageName: String): Map<String, Any?> {
        return evidenceExtractor.getManifestSummary(packageName)
    }

    fun getManifestXml(packageName: String): String {
        return evidenceExtractor.getManifestXml(packageName)
    }

    fun extractPubPackages(packageName: String): Map<String, Any?> {
        return evidenceExtractor.extractPubPackages(packageName)
    }

    fun getCustomFolderUri(): String? {
        return operationsHandler.getCustomFolderUri()
    }

    fun setCustomFolderUri(uri: String?) {
        operationsHandler.setCustomFolderUri(uri)
    }

    fun extractApk(packageName: String, extractSplits: Boolean, customFolderUri: String? = null): Map<String, Any?> {
        return operationsHandler.extractApk(packageName, extractSplits, customFolderUri)
    }

    fun launchApp(packageName: String): Boolean {
        return operationsHandler.launchApp(packageName)
    }

    fun uninstallApp(packageName: String) {
        operationsHandler.uninstallApp(packageName)
    }

    fun openAppSettings(packageName: String) {
        operationsHandler.openAppSettings(packageName)
    }

    fun openPlayStore(packageName: String) {
        operationsHandler.openPlayStore(packageName)
    }

    fun openFolder(folderUriOrPath: String? = null): Boolean {
        return operationsHandler.openFolder(folderUriOrPath)
    }
}
