package com.stardust.framex

import android.content.ContentValues
import android.content.Context
import android.content.Intent
import android.content.pm.PackageManager
import android.net.Uri
import android.os.Build
import android.os.Environment
import android.provider.MediaStore
import android.provider.Settings
import androidx.core.content.FileProvider
import androidx.documentfile.provider.DocumentFile
import java.io.File
import java.io.FileOutputStream
import java.util.zip.ZipEntry
import java.util.zip.ZipOutputStream

// Manages file extractions, Storage Access Framework (SAF) trees, uninstallation, sharing, and folder views.
class AppOperationsHandler(
    private val context: Context,
    private val metadataScanner: AppMetadataScanner,
    private val evidenceExtractor: AppEvidenceExtractor
) {
    private val pm: PackageManager
        get() = context.packageManager

    fun getCustomFolderUri(): String? {
        val prefs = context.getSharedPreferences("framex_prefs", Context.MODE_PRIVATE)
        return prefs.getString("custom_folder_uri", null)
    }

    fun setCustomFolderUri(uri: String?) {
        val prefs = context.getSharedPreferences("framex_prefs", Context.MODE_PRIVATE)
        prefs.edit().putString("custom_folder_uri", uri).apply()
    }

    fun shareApk(packageName: String) {
        val info = metadataScanner.applicationInfo(packageName) ?: return
        val srcFile = File(info.sourceDir)
        if (!srcFile.exists()) return

        val shareDir = File(context.cacheDir, "shared_apks")
        if (!shareDir.exists()) {
            shareDir.mkdirs()
        }
        try {
            shareDir.listFiles()?.forEach { it.delete() }
        } catch (_: Exception) {}

        val destFile = File(shareDir, "$packageName.apk")
        try {
            srcFile.inputStream().use { input ->
                destFile.outputStream().use { output ->
                    input.copyTo(output, bufferSize = 64 * 1024)
                }
            }
        } catch (e: Exception) {
            destFile.delete()
        }

        val fileToShare = if (destFile.exists()) destFile else srcFile
        val uri =
                FileProvider.getUriForFile(
                        context,
                        "${context.packageName}.fileprovider",
                        fileToShare,
                )
        val label = pm.getApplicationLabel(info).toString()
        val intent =
                Intent(Intent.ACTION_SEND).apply {
                    type = "application/vnd.android.package-archive"
                    putExtra(Intent.EXTRA_STREAM, uri)
                    putExtra(Intent.EXTRA_SUBJECT, "$packageName.apk")
                    addFlags(Intent.FLAG_GRANT_READ_URI_PERMISSION)
                }
        val chooser =
                Intent.createChooser(intent, "Share $label APK").apply {
                    addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
                }
        context.startActivity(chooser)
    }

    fun extractApk(packageName: String, extractSplits: Boolean, customFolderUri: String? = null): Map<String, Any?> {
        try {
            val appInfo = metadataScanner.applicationInfo(packageName) ?: return mapOf("error" to "not_found")
            val pInfo = metadataScanner.packageInfo(packageName, 0)

            val cleanName = pm.getApplicationLabel(appInfo).toString().replace("[\\\\/:*?\"<>|\\s]".toRegex(), "_")
            val cleanVersion = (pInfo.versionName ?: "1.0").replace("[\\\\/:*?\"<>|\\s]".toRegex(), "_")
            val baseName = "${cleanName}_v${cleanVersion}"

            val baseApkPath = appInfo.sourceDir ?: return mapOf("error" to "no_apk")
            val splits = appInfo.splitSourceDirs
            val hasSplits = !splits.isNullOrEmpty()
            val packageAsApks = extractSplits && hasSplits

            val fileName = if (packageAsApks) "$baseName.apks" else "$baseName.apk"
            val mimeType = if (packageAsApks) "application/zip" else "application/vnd.android.package-archive"

            // 1. Write to custom SAF Folder Uri if provided
            if (!customFolderUri.isNullOrEmpty()) {
                val treeUri = Uri.parse(customFolderUri)
                val pickedDir = DocumentFile.fromTreeUri(context, treeUri)
                        ?: return mapOf("error" to "invalid_custom_folder")

                if (!pickedDir.exists() || !pickedDir.isDirectory) {
                    return mapOf("error" to "custom_folder_unreachable")
                }

                // Delete existing to avoid duplicates
                val existing = pickedDir.findFile(fileName)
                existing?.delete()

                val newFile = pickedDir.createFile(mimeType, fileName)
                        ?: return mapOf("error" to "create_document_failed")

                context.contentResolver.openOutputStream(newFile.uri).use { outputStream ->
                    if (outputStream == null) return mapOf("error" to "output_stream_null")
                    if (packageAsApks) {
                        ZipOutputStream(outputStream).use { zipOut ->
                            zipOut.setLevel(java.util.zip.Deflater.NO_COMPRESSION)
                            addFileToZip(zipOut, File(baseApkPath), "base.apk")
                            splits!!.forEach { splitPath ->
                                val splitFile = File(splitPath)
                                if (splitFile.exists()) {
                                    addFileToZip(zipOut, splitFile, splitFile.name)
                                }
                            }
                        }
                    } else {
                        File(baseApkPath).inputStream().use { input ->
                            input.copyTo(outputStream, bufferSize = 64 * 1024)
                        }
                    }
                }

                return mapOf(
                    "success" to true,
                    "fileName" to fileName,
                    "path" to (pickedDir.name ?: "Custom Folder") + "/" + fileName,
                    "uri" to newFile.uri.toString()
                )
            }

            // 2. Default: MediaStore Q+ or File legacy under Downloads/FrameX
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
                val resolver = context.contentResolver
                
                val uriCollection = MediaStore.Downloads.EXTERNAL_CONTENT_URI
                val selection = "${MediaStore.MediaColumns.DISPLAY_NAME} = ? AND ${MediaStore.MediaColumns.RELATIVE_PATH} = ?"
                val selectionArgs = arrayOf(fileName, Environment.DIRECTORY_DOWNLOADS + "/FrameX/")
                try {
                    resolver.delete(uriCollection, selection, selectionArgs)
                } catch (_: Exception) {}

                val contentValues = ContentValues().apply {
                    put(MediaStore.MediaColumns.DISPLAY_NAME, fileName)
                    put(MediaStore.MediaColumns.MIME_TYPE, mimeType)
                    put(MediaStore.MediaColumns.RELATIVE_PATH, Environment.DIRECTORY_DOWNLOADS + "/FrameX/")
                    put(MediaStore.MediaColumns.IS_PENDING, 1)
                }

                val uri = resolver.insert(uriCollection, contentValues)
                        ?: return mapOf("error" to "media_store_insert_failed")

                resolver.openOutputStream(uri).use { outputStream ->
                    if (outputStream == null) return mapOf("error" to "output_stream_null")

                    if (packageAsApks) {
                        ZipOutputStream(outputStream).use { zipOut ->
                            zipOut.setLevel(java.util.zip.Deflater.NO_COMPRESSION)
                            addFileToZip(zipOut, File(baseApkPath), "base.apk")
                            splits!!.forEach { splitPath ->
                                val splitFile = File(splitPath)
                                if (splitFile.exists()) {
                                    addFileToZip(zipOut, splitFile, splitFile.name)
                                }
                            }
                        }
                    } else {
                        File(baseApkPath).inputStream().use { input ->
                            input.copyTo(outputStream, bufferSize = 64 * 1024)
                        }
                    }
                }

                contentValues.clear()
                contentValues.put(MediaStore.MediaColumns.IS_PENDING, 0)
                resolver.update(uri, contentValues, null, null)

                return mapOf(
                    "success" to true,
                    "fileName" to fileName,
                    "path" to "Downloads/FrameX/$fileName",
                    "uri" to uri.toString()
                )
            } else {
                val downloadsDir = Environment.getExternalStoragePublicDirectory(Environment.DIRECTORY_DOWNLOADS)
                val framexDir = File(downloadsDir, "FrameX")
                if (!framexDir.exists() && !framexDir.mkdirs()) {
                    return mapOf("error" to "create_directory_failed")
                }

                val destFile = File(framexDir, fileName)
                destFile.outputStream().use { output ->
                    if (packageAsApks) {
                        ZipOutputStream(output).use { zipOut ->
                            zipOut.setLevel(java.util.zip.Deflater.NO_COMPRESSION)
                            addFileToZip(zipOut, File(baseApkPath), "base.apk")
                            splits!!.forEach { splitPath ->
                                val splitFile = File(splitPath)
                                if (splitFile.exists()) {
                                    addFileToZip(zipOut, splitFile, splitFile.name)
                                }
                            }
                        }
                    } else {
                        File(baseApkPath).inputStream().use { input ->
                            input.copyTo(output, bufferSize = 64 * 1024)
                        }
                    }
                }

                return mapOf(
                    "success" to true,
                    "fileName" to fileName,
                    "path" to destFile.absolutePath,
                    "uri" to destFile.absolutePath
                )
            }
        } catch (e: Exception) {
            return mapOf("error" to (e.message ?: "unknown_error"))
        }
    }

    private fun addFileToZip(zipOut: ZipOutputStream, file: File, entryName: String) {
        file.inputStream().use { input ->
            val entry = ZipEntry(entryName)
            zipOut.putNextEntry(entry)
            input.copyTo(zipOut, bufferSize = 64 * 1024)
            zipOut.closeEntry()
        }
    }

    fun launchApp(packageName: String): Boolean {
        val intent = pm.getLaunchIntentForPackage(packageName) ?: return false
        intent.addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
        context.startActivity(intent)
        return true
    }

    fun uninstallApp(packageName: String) {
        val intent = Intent(Intent.ACTION_DELETE).apply {
            data = Uri.parse("package:$packageName")
            addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
        }
        context.startActivity(intent)
    }

    fun openAppSettings(packageName: String) {
        val intent = Intent(Settings.ACTION_APPLICATION_DETAILS_SETTINGS).apply {
            data = Uri.parse("package:$packageName")
            addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
        }
        context.startActivity(intent)
    }

    fun openPlayStore(packageName: String) {
        val intent = Intent(Intent.ACTION_VIEW).apply {
            data = Uri.parse("market://details?id=$packageName")
            addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
        }
        try {
            context.startActivity(intent)
        } catch (_: Exception) {
            val webIntent = Intent(Intent.ACTION_VIEW).apply {
                data = Uri.parse("https://play.google.com/store/apps/details?id=$packageName")
                addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
            }
            context.startActivity(webIntent)
        }
    }

    fun openFolder(folderUriOrPath: String? = null): Boolean {
        val persistedUri = getCustomFolderUri()
        val target = if (!persistedUri.isNullOrEmpty()) persistedUri else folderUriOrPath
        
        try {
            if (!target.isNullOrEmpty() && target.startsWith("content://")) {
                val treeUri = Uri.parse(target)
                var docUri = treeUri
                try {
                    if (android.provider.DocumentsContract.isTreeUri(treeUri)) {
                        val docId = android.provider.DocumentsContract.getTreeDocumentId(treeUri)
                        docUri = android.provider.DocumentsContract.buildDocumentUriUsingTree(treeUri, docId)
                    }
                } catch (_: Exception) {}

                val intents = listOf(
                    Intent(Intent.ACTION_VIEW).apply {
                        data = docUri
                        type = "vnd.android.document/directory"
                        addFlags(Intent.FLAG_GRANT_READ_URI_PERMISSION or Intent.FLAG_GRANT_WRITE_URI_PERMISSION)
                        addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
                    },
                    Intent("android.provider.action.BROWSE").apply {
                        data = docUri
                        addFlags(Intent.FLAG_GRANT_READ_URI_PERMISSION or Intent.FLAG_GRANT_WRITE_URI_PERMISSION)
                        addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
                    },
                    Intent(Intent.ACTION_VIEW).apply {
                        data = treeUri
                        type = "vnd.android.document/directory"
                        addFlags(Intent.FLAG_GRANT_READ_URI_PERMISSION or Intent.FLAG_GRANT_WRITE_URI_PERMISSION)
                        addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
                    },
                    Intent("android.provider.action.BROWSE").apply {
                        data = treeUri
                        addFlags(Intent.FLAG_GRANT_READ_URI_PERMISSION or Intent.FLAG_GRANT_WRITE_URI_PERMISSION)
                        addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
                    }
                )

                for (intent in intents) {
                    try {
                        context.startActivity(intent)
                        return true
                    } catch (_: Exception) {}
                }
            }
        } catch (_: Exception) {}

        val framexDir = File(Environment.getExternalStoragePublicDirectory(Environment.DIRECTORY_DOWNLOADS), "FrameX")
        try {
            if (!framexDir.exists()) {
                framexDir.mkdirs()
            }
        } catch (_: Exception) {}

        val fileManagerPackages = listOf(
            "com.google.android.documentsui",
            "com.google.android.apps.nbu.files",
            "com.sec.android.app.myfiles",
            "com.mi.android.globalFileexplorer",
            "com.android.filemanager",
            "com.oneplus.filemanager",
            "com.coloros.filemanager",
            "com.heytap.filemanager",
            "pl.solidexplorer2",
            "com.estrongs.android.pop"
        )

        try {
            val fileProviderUri = FileProvider.getUriForFile(
                context,
                "${context.packageName}.fileprovider",
                framexDir
            )

            for (pkg in fileManagerPackages) {
                try {
                    val intent = Intent(Intent.ACTION_VIEW).apply {
                        setDataAndType(fileProviderUri, "vnd.android.document/directory")
                        addFlags(Intent.FLAG_GRANT_READ_URI_PERMISSION or Intent.FLAG_GRANT_WRITE_URI_PERMISSION)
                        addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
                        setPackage(pkg)
                    }
                    context.startActivity(intent)
                    return true
                } catch (_: Exception) {}

                try {
                    val intent = Intent(Intent.ACTION_VIEW).apply {
                        setDataAndType(fileProviderUri, "resource/folder")
                        addFlags(Intent.FLAG_GRANT_READ_URI_PERMISSION or Intent.FLAG_GRANT_WRITE_URI_PERMISSION)
                        addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
                        setPackage(pkg)
                    }
                    context.startActivity(intent)
                    return true
                } catch (_: Exception) {}
            }
        } catch (_: Exception) {}

        val documentUris = listOf(
            "content://com.android.externalstorage.documents/tree/primary%3ADownload/document/primary%3ADownload%2FFrameX",
            "content://com.android.externalstorage.documents/tree/primary%3ADownload/document/primary%3ADownload%2FFrameX%2F",
            "content://com.android.providers.downloads.documents/tree/downloads/document/raw%3A%2Fstorage%2Femulated%2F0%2FDownload%2FFrameX",
            "content://com.android.providers.downloads.documents/tree/downloads/document/raw%3A%2Fstorage%2Femulated%2F0%2FDownload%2FFrameX%2F",
            "content://com.android.externalstorage.documents/document/primary%3ADownload%2FFrameX",
            "content://com.android.externalstorage.documents/tree/primary%3ADownload%2FFrameX",
            "content://com.android.providers.downloads.documents/document/raw%3A%2Fstorage%2Femulated%2F0%2FDownload%2FFrameX",
            "content://com.android.externalstorage.documents/tree/primary%3ADownload",
            "content://com.android.externalstorage.documents/document/primary%3ADownload"
        )

        for (uriStr in documentUris) {
            val uri = Uri.parse(uriStr)
            val intents = listOf(
                Intent(Intent.ACTION_VIEW).apply {
                    data = uri
                    type = "vnd.android.document/directory"
                    addFlags(Intent.FLAG_GRANT_READ_URI_PERMISSION or Intent.FLAG_GRANT_WRITE_URI_PERMISSION)
                    addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
                },
                Intent("android.provider.action.BROWSE").apply {
                    data = uri
                    addFlags(Intent.FLAG_GRANT_READ_URI_PERMISSION or Intent.FLAG_GRANT_WRITE_URI_PERMISSION)
                    addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
                }
            )

            for (intent in intents) {
                try {
                    context.startActivity(intent)
                    return true
                } catch (_: Exception) {}
            }
        }

        try {
            val fileProviderUri = FileProvider.getUriForFile(
                context,
                "${context.packageName}.fileprovider",
                framexDir
            )
            val intent = Intent(Intent.ACTION_VIEW).apply {
                setDataAndType(fileProviderUri, "vnd.android.document/directory")
                addFlags(Intent.FLAG_GRANT_READ_URI_PERMISSION or Intent.FLAG_GRANT_WRITE_URI_PERMISSION)
                addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
            }
            context.startActivity(intent)
            return true
        } catch (_: Exception) {}

        try {
            val intent = Intent(android.app.DownloadManager.ACTION_VIEW_DOWNLOADS).apply {
                addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
            }
            context.startActivity(intent)
            return true
        } catch (_: Exception) {}

        val fileUri = Uri.fromFile(framexDir)
        for (pkg in fileManagerPackages) {
            try {
                val intent = Intent(Intent.ACTION_VIEW).apply {
                    setDataAndType(fileUri, "vnd.android.document/directory")
                    addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
                    setPackage(pkg)
                }
                context.startActivity(intent)
                return true
            } catch (_: Exception) {}
            
            try {
                val intent = Intent(Intent.ACTION_VIEW).apply {
                    setDataAndType(fileUri, "resource/folder")
                    addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
                    setPackage(pkg)
                }
                context.startActivity(intent)
                return true
            } catch (_: Exception) {}
        }

        try {
            val oldPolicy = android.os.StrictMode.getVmPolicy()
            val builder = android.os.StrictMode.VmPolicy.Builder()
            android.os.StrictMode.setVmPolicy(builder.build())
            
            var opened = false
            
            try {
                val intent = Intent(Intent.ACTION_VIEW).apply {
                    setDataAndType(fileUri, "vnd.android.document/directory")
                    addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
                }
                context.startActivity(intent)
                opened = true
            } catch (_: Exception) {}

            if (!opened) {
                try {
                    val intent = Intent(Intent.ACTION_VIEW).apply {
                        setDataAndType(fileUri, "resource/folder")
                        addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
                    }
                    context.startActivity(intent)
                    opened = true
                } catch (_: Exception) {}
            }

            if (!opened) {
                try {
                    val intent = Intent(Intent.ACTION_VIEW).apply {
                        data = fileUri
                        addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
                    }
                    context.startActivity(intent)
                    opened = true
                } catch (_: Exception) {}
            }

            android.os.StrictMode.setVmPolicy(oldPolicy)
            if (opened) return true
        } catch (_: Exception) {}

        return false
    }
}
