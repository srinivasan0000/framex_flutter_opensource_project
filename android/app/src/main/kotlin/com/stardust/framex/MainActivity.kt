package com.stardust.framex

import android.content.Intent
import android.provider.Settings
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import java.util.concurrent.Executors

class MainActivity : FlutterActivity() {

    private val channelName = "framex/apps"
    private val executor = Executors.newFixedThreadPool(4)
    private var pendingFolderResult: MethodChannel.Result? = null
    private val folderPickerRequestCode = 9999

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)

        val scanner = AppScanner(applicationContext)
        val channel = MethodChannel(flutterEngine.dartExecutor.binaryMessenger, channelName)

        channel.setMethodCallHandler { call, result ->
            // Execute MethodChannel calls asynchronously off the UI thread.
            executor.execute {
                try {
                    val response: Any? =
                            when (call.method) {
                                "getInstalledApps" -> {
                                    val includeSystem =
                                            call.argument<Boolean>("includeSystem") ?: false
                                    scanner.getInstalledApps(includeSystem)
                                }
                                "scanEvidence" -> {
                                    val pkg =
                                            call.argument<String>("packageName")
                                                    ?: throw IllegalArgumentException(
                                                            "packageName is required"
                                                    )
                                    val forceFullScan =
                                            call.argument<Boolean>("forceFullScan") ?: false
                                    val customLibs = call.argument<List<String>>("libCandidates")
                                    val customMarkers = call.argument<List<String>>("markerCandidates")
                                    val customComponents = call.argument<List<String>>("componentCandidates")
                                    val customDexPrefixes = call.argument<List<String>>("dexPrefixCandidates")
                                    scanner.scanEvidence(
                                            pkg,
                                            forceFullScan,
                                            customLibs,
                                            customMarkers,
                                            customComponents,
                                            customDexPrefixes
                                    )
                                }
                                "getAppIcon" -> {
                                    val pkg =
                                            call.argument<String>("packageName")
                                                    ?: throw IllegalArgumentException(
                                                            "packageName is required"
                                                    )
                                    scanner.getAppIcon(pkg)
                                }
                                "getStorageInfo" -> {
                                    val pkg =
                                            call.argument<String>("packageName")
                                                    ?: throw IllegalArgumentException(
                                                            "packageName is required"
                                                    )
                                    scanner.getStorageInfo(pkg)
                                }
                                "hasUsageAccess" -> scanner.hasUsageAccess()
                                "openUsageAccessSettings" -> {
                                    scanner.openUsageAccessSettings()
                                    true
                                }
                                "getManifestSummary" -> {
                                    val pkg =
                                            call.argument<String>("packageName")
                                                    ?: throw IllegalArgumentException(
                                                            "packageName is required"
                                                    )
                                    scanner.getManifestSummary(pkg)
                                }
                                "getManifestXml" -> {
                                    val pkg =
                                            call.argument<String>("packageName")
                                                    ?: throw IllegalArgumentException(
                                                            "packageName is required"
                                                    )
                                    scanner.getManifestXml(pkg)
                                }
                                "extractPubPackages" -> {
                                    val pkg =
                                            call.argument<String>("packageName")
                                                    ?: throw IllegalArgumentException(
                                                            "packageName is required"
                                                    )
                                    scanner.extractPubPackages(pkg)
                                }
                                "shareApk" -> {
                                    val pkg =
                                            call.argument<String>("packageName")
                                                    ?: throw IllegalArgumentException(
                                                            "packageName is required"
                                                    )
                                    scanner.shareApk(pkg)
                                    true
                                }
                                "getCustomFolderUri" -> scanner.getCustomFolderUri()
                                "setCustomFolderUri" -> {
                                    val uri = call.argument<String>("uri")
                                    scanner.setCustomFolderUri(uri)
                                    true
                                }
                                "extractApk" -> {
                                    val pkg =
                                            call.argument<String>("packageName")
                                                    ?: throw IllegalArgumentException(
                                                            "packageName is required"
                                                    )
                                    val extractSplits =
                                            call.argument<Boolean>("extractSplits") ?: false
                                    val customFolderUri =
                                            call.argument<String>("customFolderUri")
                                    scanner.extractApk(pkg, extractSplits, customFolderUri)
                                }
                                "launchApp" -> {
                                    val pkg =
                                            call.argument<String>("packageName")
                                                    ?: throw IllegalArgumentException(
                                                            "packageName is required"
                                                    )
                                    scanner.launchApp(pkg)
                                }
                                "uninstallApp" -> {
                                    val pkg =
                                            call.argument<String>("packageName")
                                                    ?: throw IllegalArgumentException(
                                                            "packageName is required"
                                                    )
                                    runOnUiThread {
                                        val intent = Intent(Intent.ACTION_DELETE).apply {
                                            data = android.net.Uri.parse("package:$pkg")
                                        }
                                        this@MainActivity.startActivity(intent)
                                    }
                                    true
                                }
                                "openAppSettings" -> {
                                    val pkg =
                                            call.argument<String>("packageName")
                                                    ?: throw IllegalArgumentException(
                                                            "packageName is required"
                                                    )
                                    scanner.openAppSettings(pkg)
                                    true
                                }
                                "openPlayStore" -> {
                                    val pkg =
                                            call.argument<String>("packageName")
                                                    ?: throw IllegalArgumentException(
                                                            "packageName is required"
                                                    )
                                    scanner.openPlayStore(pkg)
                                    true
                                }
                                "openFolder" -> {
                                    val customFolderUri =
                                            call.argument<String>("customFolderUri")
                                    scanner.openFolder(customFolderUri)
                                }
                                "selectCustomFolder" -> {
                                    runOnUiThread {
                                        try {
                                            pendingFolderResult = result
                                            val intent = Intent(Intent.ACTION_OPEN_DOCUMENT_TREE)
                                            startActivityForResult(intent, folderPickerRequestCode)
                                        } catch (e: Exception) {
                                            result.error("PICKER_ERROR", e.message, null)
                                            pendingFolderResult = null
                                        }
                                    }
                                    NOT_RESPONDED
                                }
                                "launchUrl" -> {
                                    val url = call.argument<String>("url")
                                            ?: throw IllegalArgumentException("url is required")
                                    val intent = Intent(Intent.ACTION_VIEW, android.net.Uri.parse(url)).apply {
                                        flags = Intent.FLAG_ACTIVITY_NEW_TASK
                                    }
                                    applicationContext.startActivity(intent)
                                    true
                                }
                                "shareText" -> {
                                    val text = call.argument<String>("text")
                                            ?: throw IllegalArgumentException("text is required")
                                    val title = call.argument<String>("title") ?: "Share via"
                                    val intent = Intent(Intent.ACTION_SEND).apply {
                                        type = "text/plain"
                                        putExtra(Intent.EXTRA_TEXT, text)
                                    }
                                    val chooser = Intent.createChooser(intent, title).apply {
                                        flags = Intent.FLAG_ACTIVITY_NEW_TASK
                                    }
                                    applicationContext.startActivity(chooser)
                                    true
                                }
                                "getThemeMode" -> {
                                    val prefs = applicationContext.getSharedPreferences("framex_prefs", android.content.Context.MODE_PRIVATE)
                                    prefs.getString("theme_mode", "dark")
                                }
                                "setThemeMode" -> {
                                    val theme = call.argument<String>("themeMode") ?: "dark"
                                    val prefs = applicationContext.getSharedPreferences("framex_prefs", android.content.Context.MODE_PRIVATE)
                                    prefs.edit().putString("theme_mode", theme).apply()
                                    true
                                }
                                else -> NOT_IMPLEMENTED
                            }

                    runOnUiThread {
                        if (response === NOT_RESPONDED) {
                            // Will respond asynchronously via onActivityResult
                        } else if (response === NOT_IMPLEMENTED) {
                            result.notImplemented()
                        } else {
                            result.success(response)
                        }
                    }
                } catch (e: Exception) {
                    runOnUiThread { result.error("SCAN_ERROR", e.message, null) }
                }
            }
        }
    }

    override fun onActivityResult(requestCode: Int, resultCode: Int, data: Intent?) {
        super.onActivityResult(requestCode, resultCode, data)
        if (requestCode == folderPickerRequestCode) {
            val result = pendingFolderResult
            pendingFolderResult = null
            if (resultCode == RESULT_OK && data != null) {
                val treeUri = data.data
                if (treeUri != null) {
                    val takeFlags = Intent.FLAG_GRANT_READ_URI_PERMISSION or Intent.FLAG_GRANT_WRITE_URI_PERMISSION
                    try {
                        contentResolver.takePersistableUriPermission(treeUri, takeFlags)
                    } catch (_: Exception) {}
                    result?.success(treeUri.toString())
                } else {
                    result?.success(null)
                }
            } else {
                result?.success(null)
            }
        }
    }

    override fun onDestroy() {
        executor.shutdown()
        super.onDestroy()
    }

    companion object {
        private val NOT_IMPLEMENTED = Any()
        private val NOT_RESPONDED = Any()
    }
}
