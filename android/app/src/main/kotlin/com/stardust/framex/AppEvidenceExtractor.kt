package com.stardust.framex

import android.content.Context
import android.content.pm.ApplicationInfo
import android.content.pm.PackageInfo
import android.content.pm.PackageManager
import android.content.res.AssetManager
import android.content.res.XmlResourceParser
import android.graphics.Bitmap
import android.graphics.Canvas
import android.graphics.drawable.BitmapDrawable
import android.graphics.drawable.Drawable
import android.os.Build
import org.xmlpull.v1.XmlPullParser
import java.io.ByteArrayOutputStream
import java.io.File
import java.security.MessageDigest
import java.util.TreeSet
import java.util.zip.ZipEntry
import java.util.zip.ZipFile

// Extracts framework evidence from APK files (ZIP entry matches, AndroidManifest binaries, and DEX byte-streams).
class AppEvidenceExtractor(
    private val context: Context,
    private val metadataScanner: AppMetadataScanner
) {
    private val pm: PackageManager
        get() = context.packageManager

    /** Candidate native library basenames we care about (matched case-insensitively). */
    val libCandidates: List<String> =
            listOf(
                    // Flutter
                    "libflutter.so",
                    "libapp.so",
                    // React Native
                    "libreactnativejni.so",
                    "libhermes.so",
                    "libhermes-executor-release.so",
                    "libjsc.so",
                    "libjscexecutor.so",
                    "libreactnative.so",
                    // Unity
                    "libunity.so",
                    "libil2cpp.so",
                    "libmono.so",
                    // Xamarin / .NET MAUI
                    "libmonodroid.so",
                    "libmonosgen-2.0.so",
                    "libxamarin-app.so",
                    "libxa-internal-api.so",
                    "libnet6-android.so",
                    "libnet7-android.so",
                    "libnet8-android.so",
                    "libnet9-android.so",
                    // NativeScript
                    "libNativeScript.so",
                    // Qt
                    "libQt5Core.so",
                    "libQt6Core.so",
                    // Unreal Engine
                    "libUnreal.so",
                    "libUE4.so",
                    "libUE5.so",
                    // Cocos2d-x
                    "libcocos2djs.so",
                    "libcocos2dcpp.so",
                    "libcocos.so",
                    // Godot
                    "libgodot_android.so",
                    // Kivy / Python
                    "libpython3.so",
                    "libmain.so",
                    "libSDL2.so",
                    // Defold
                    "libdefold.so",
            )

    /** Candidate file/asset path markers (matched by substring, case-insensitive). */
    val markerCandidates: List<String> =
            listOf(
                    // Flutter
                    "assets/flutter_assets/",
                    // React Native
                    "assets/index.android.bundle",
                    // Unity — engine-exclusive (NOT shipped by Unity Ads SDK)
                    "assets/bin/data/",
                    "assets/bin/data/managed/",
                    "unity default resources",
                    "globalgamemanagers",
                    // Unity Ads SDK marker (indicates ads SDK embed, NOT game engine)
                    "assets/unityads/",
                    // Xamarin / MAUI
                    "assemblies/",
                    // Cordova / PhoneGap
                    "assets/www/cordova.js",
                    // Capacitor
                    "assets/capacitor.config.json",
                    "assets/public/",
                    // Ionic (web assets)
                    "assets/www/",
                    // Compose
                    "androidx.compose",
                    // Kotlin Multiplatform
                    "kotlin/kotlin.kotlin_builtins",
            )

    /**
     * Framework-specific component class names that appear in AndroidManifest.xml. Matched against
     * the decoded manifest (substring, case-insensitive). This is the "manifest evidence channel".
     */
    val componentCandidates: List<String> =
            listOf(
                    "io.flutter.embedding.android.FlutterActivity",
                    "io.flutter.app.FlutterApplication",
                    "com.facebook.react.ReactActivity",
                    "com.facebook.react.ReactApplication",
                    "com.unity3d.player.UnityPlayerActivity",
                    // Unity Ads SDK service (distinguishes ads embed from game engine)
                    "com.unity3d.services.ads.UnityAdsService",
                    "mono.MonoRuntimeProvider",
                    "com.getcapacitor.BridgeActivity",
                    "org.apache.cordova.CordovaActivity",
                    "com.tns.NativeScriptApplication",
                    "org.godotengine.godot.Godot",
            )

    /**
     * Framework package prefixes (in DEX "type descriptor" form) used by the "dex evidence
     * channel". The class-name string table of classes*.dex is scanned for these prefixes.
     */
    val dexPrefixCandidates: List<String> =
            listOf(
                    "Lio/flutter/",
                    "Lcom/facebook/react/",
                    "Lcom/unity3d/",
                    "Lmono/android/",
                    "Lcrc64", // Xamarin generated callable wrappers
                    "Lcom/getcapacitor/",
                    "Lorg/apache/cordova/",
                    "Lcom/tns/",
                    "Lorg/godotengine/",
                    "Lorg/qtproject/",
                    "Lorg/cocos2dx/",
                    "Lorg/kivy/",
            )

    fun scanEvidence(
            packageName: String,
            forceFullScan: Boolean = false,
            customLibs: List<String>? = null,
            customMarkers: List<String>? = null,
            customComponents: List<String>? = null,
            customDexPrefixes: List<String>? = null
    ): Map<String, Any?> {
        val appInfo = metadataScanner.applicationInfo(packageName) ?: return mapOf("error" to "not_found")

        val apkPaths = LinkedHashSet<String>()
        appInfo.sourceDir?.let { apkPaths.add(it) }
        appInfo.splitSourceDirs?.forEach { apkPaths.add(it) }

        val foundLibs = LinkedHashSet<String>()
        val foundMarkers = LinkedHashSet<String>()
        val foundDexPackages = LinkedHashSet<String>()

        val activeLibs = customLibs ?: libCandidates
        val activeMarkers = customMarkers ?: markerCandidates
        val activeComponents = customComponents ?: componentCandidates
        val activeDexPrefixes = customDexPrefixes ?: dexPrefixCandidates

        val libNeedles = activeLibs.map { it.lowercase() }
        val markerNeedles = activeMarkers.map { it.lowercase() }
        val dexNeedles = activeDexPrefixes.map { it.toByteArray(Charsets.US_ASCII) }
        val dexMatched = BooleanArray(activeDexPrefixes.size)

        val dexEntriesToScan = ArrayList<Pair<String, ZipEntry>>()

        for (path in apkPaths) {
            try {
                ZipFile(path).use { zip ->
                    val entries = zip.entries()
                    while (entries.hasMoreElements()) {
                        val entry: ZipEntry = entries.nextElement()
                        val name = entry.name
                        val lower = name.lowercase()

                        // Native libs live under lib/<abi>/<name>.so — match by basename.
                        if (lower.endsWith(".so")) {
                            val base = lower.substringAfterLast('/')
                            for (i in libNeedles.indices) {
                                if (base == libNeedles[i]) {
                                    foundLibs.add(activeLibs[i])
                                }
                            }
                        }

                        for (i in markerNeedles.indices) {
                            if (lower.contains(markerNeedles[i])) {
                                foundMarkers.add(activeMarkers[i])
                            }
                        }

                        if (lower.endsWith(".dex")) {
                            dexEntriesToScan.add(Pair(path, entry))
                        }
                    }
                }
            } catch (_: Exception) {
                // Unreadable split or protected APK; skip and rely on remaining evidence.
            }
        }

        // Manifest evidence channel: framework-specific components declared in the manifest.
        val foundComponents = scanManifestComponents(packageName, activeComponents)

        val hasStrongEvidence = foundLibs.isNotEmpty() || foundComponents.isNotEmpty() || foundMarkers.isNotEmpty()
        val shouldScanDex = forceFullScan || !hasStrongEvidence

        if (shouldScanDex && dexEntriesToScan.isNotEmpty()) {
            val groupedDex = dexEntriesToScan.groupBy { it.first }
            for ((path, pairs) in groupedDex) {
                try {
                    ZipFile(path).use { zip ->
                        for (pair in pairs) {
                            val entry = zip.getEntry(pair.second.name) ?: continue
                            zip.getInputStream(entry).use { stream ->
                                searchStream(stream, dexNeedles, dexMatched)
                            }
                        }
                    }
                } catch (_: Exception) {
                }
            }

            for (i in dexMatched.indices) {
                if (dexMatched[i]) foundDexPackages.add(activeDexPrefixes[i])
            }
        }

        return mapOf(
                "packageName" to packageName,
                "nativeLibs" to foundLibs.toList(),
                "markers" to foundMarkers.toList(),
                "dexPackages" to foundDexPackages.toList(),
                "componentMarkers" to foundComponents.toList(),
        )
    }

    private fun searchStream(
            input: java.io.InputStream,
            needles: List<ByteArray>,
            matched: BooleanArray,
    ) {
        val maxNeedle = needles.maxOfOrNull { it.size } ?: return
        val overlap = (maxNeedle - 1).coerceAtLeast(0)
        val chunkSize = 64 * 1024
        val buffer = ByteArray(chunkSize + overlap)
        var carried = 0
        while (true) {
            val read = input.read(buffer, carried, chunkSize)
            if (read <= 0) break
            val available = carried + read
            for (i in needles.indices) {
                if (!matched[i] && indexOf(buffer, available, needles[i]) >= 0) {
                    matched[i] = true
                }
            }
            if (matched.all { it }) return
            val keep = overlap.coerceAtMost(available)
            System.arraycopy(buffer, available - keep, buffer, 0, keep)
            carried = keep
        }
    }

    private fun indexOf(haystack: ByteArray, length: Int, needle: ByteArray): Int {
        if (needle.isEmpty() || needle.size > length) return -1
        val last = length - needle.size
        outer@ for (i in 0..last) {
            for (j in needle.indices) {
                if (haystack[i + j] != needle[j]) continue@outer
            }
            return i
        }
        return -1
    }

    private fun scanManifestComponents(packageName: String, candidates: List<String>): Set<String> {
        val xml = try {
            decodeManifestXml(packageName)
        } catch (_: Exception) {
            null
        } ?: return emptySet()
        val lower = xml.lowercase()
        val found = LinkedHashSet<String>()
        for (candidate in candidates) {
            if (lower.contains(candidate.lowercase())) found.add(candidate)
        }
        return found
    }

    fun getAppIcon(packageName: String): ByteArray? {
        return try {
            val drawable: Drawable = pm.getApplicationIcon(packageName)
            drawableToPng(drawable)
        } catch (e: PackageManager.NameNotFoundException) {
            null
        }
    }

    private fun drawableToPng(drawable: Drawable): ByteArray {
        val bitmap: Bitmap =
                if (drawable is BitmapDrawable && drawable.bitmap != null) {
                    drawable.bitmap
                } else {
                    val width = drawable.intrinsicWidth.coerceAtLeast(1)
                    val height = drawable.intrinsicHeight.coerceAtLeast(1)
                    val bmp = Bitmap.createBitmap(width, height, Bitmap.Config.ARGB_8888)
                    val canvas = Canvas(bmp)
                    drawable.setBounds(0, 0, canvas.width, canvas.height)
                    drawable.draw(canvas)
                    bmp
                }
        val stream = ByteArrayOutputStream()
        bitmap.compress(Bitmap.CompressFormat.PNG, 100, stream)
        return stream.toByteArray()
    }

    fun getManifestSummary(packageName: String): Map<String, Any?> {
        val flags =
                PackageManager.GET_PERMISSIONS or
                        PackageManager.GET_ACTIVITIES or
                        PackageManager.GET_SERVICES or
                        PackageManager.GET_RECEIVERS or
                        PackageManager.GET_PROVIDERS or
                        PackageManager.GET_META_DATA
        val info =
                try {
                    metadataScanner.packageInfo(packageName, flags)
                } catch (e: PackageManager.NameNotFoundException) {
                    return mapOf("error" to "not_found")
                }
        val appInfo = info.applicationInfo

        fun names(items: Array<out android.content.pm.PackageItemInfo>?): List<String> =
                items?.mapNotNull { it.name }?.filter { it.isNotEmpty() } ?: emptyList()

        val metadata = LinkedHashMap<String, String>()
        appInfo?.metaData?.let { bundle ->
            for (key in bundle.keySet()) {
                metadata[key] = bundle.get(key)?.toString() ?: ""
            }
        }

        return mapOf(
                "packageName" to info.packageName,
                "sharedUserId" to info.sharedUserId,
                "permissions" to (info.requestedPermissions?.toList() ?: emptyList<String>()),
                "activities" to names(info.activities),
                "services" to names(info.services),
                "receivers" to names(info.receivers),
                "providers" to names(info.providers),
                "metadata" to metadata,
                "signingSha256" to signingSha256(packageName),
        )
    }

    fun getManifestXml(packageName: String): String {
        return try {
            decodeManifestXml(packageName) ?: "<!-- Unable to decode AndroidManifest.xml -->"
        } catch (e: Exception) {
            "<!-- Error decoding manifest: ${e.message} -->"
        }
    }

    private fun decodeManifestXml(packageName: String): String? {
        val appInfo = metadataScanner.applicationInfo(packageName) ?: return null
        val apkPath = appInfo.sourceDir ?: return null

        val assets = AssetManager::class.java.getDeclaredConstructor().newInstance()
        val addAssetPath = AssetManager::class.java.getMethod("addAssetPath", String::class.java)
        addAssetPath.invoke(assets, apkPath)

        val parser: XmlResourceParser = assets.openXmlResourceParser("AndroidManifest.xml")
        val sb = StringBuilder()
        var indent = 0
        try {
            var event = parser.eventType
            while (event != XmlPullParser.END_DOCUMENT) {
                when (event) {
                    XmlPullParser.START_TAG -> {
                        sb.append("  ".repeat(indent)).append('<').append(parser.name)
                        for (i in 0 until parser.attributeCount) {
                            sb.append('\n')
                                    .append("  ".repeat(indent + 2))
                                    .append(parser.getAttributeName(i))
                                    .append("=\"")
                                    .append(parser.getAttributeValue(i))
                                    .append('"')
                        }
                        sb.append(">\n")
                        indent++
                    }
                    XmlPullParser.END_TAG -> {
                        indent = (indent - 1).coerceAtLeast(0)
                        sb.append("  ".repeat(indent)).append("</").append(parser.name).append(">\n")
                    }
                    XmlPullParser.TEXT -> {
                        val text = parser.text?.trim()
                        if (!text.isNullOrEmpty()) {
                            sb.append("  ".repeat(indent)).append(text).append('\n')
                        }
                    }
                }
                event = parser.next()
            }
        } finally {
            parser.close()
            try {
                assets.javaClass.getMethod("close").invoke(assets)
            } catch (_: Exception) {}
        }
        return sb.toString()
    }

    private fun signingSha256(packageName: String): String? {
        return try {
            val signatures: Array<android.content.pm.Signature>? =
                    if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.P) {
                        val info = metadataScanner.packageInfo(packageName, PackageManager.GET_SIGNING_CERTIFICATES)
                        info.signingInfo?.let {
                            if (it.hasMultipleSigners()) it.apkContentsSigners
                            else it.signingCertificateHistory
                        }
                    } else {
                        @Suppress("DEPRECATION")
                        metadataScanner.packageInfo(packageName, PackageManager.GET_SIGNATURES).signatures
                    }
            val sig = signatures?.firstOrNull() ?: return null
            val digest = MessageDigest.getInstance("SHA-256").digest(sig.toByteArray())
            digest.joinToString(":") { "%02X".format(it) }
        } catch (_: Exception) {
            null
        }
    }

    fun extractPubPackages(packageName: String): Map<String, Any?> {
        val appInfo = metadataScanner.applicationInfo(packageName)
                ?: return mapOf("error" to "not_found")

        val apkPaths = LinkedHashSet<String>()
        appInfo.sourceDir?.let { apkPaths.add(it) }
        appInfo.splitSourceDirs?.forEach { apkPaths.add(it) }

        val rawImports = LinkedHashSet<String>()
        val needle = "package:".toByteArray(Charsets.US_ASCII)

        for (path in apkPaths) {
            try {
                ZipFile(path).use { zip ->
                    val entries = zip.entries()
                    while (entries.hasMoreElements()) {
                        val entry: ZipEntry = entries.nextElement()
                        val name = entry.name.lowercase()
                        if (name.endsWith("/libapp.so") && name.startsWith("lib/")) {
                            zip.getInputStream(entry).use { stream ->
                                extractPackageStrings(stream, needle, rawImports)
                            }
                        }
                    }
                }
            } catch (_: Exception) {
            }
        }

        if (rawImports.isEmpty()) {
            return mapOf(
                    "packageName" to packageName,
                    "packages" to emptyList<String>(),
                    "rawImports" to emptyList<String>(),
                    "error" to null
            )
        }

        val uniquePackages = TreeSet<String>()
        for (raw in rawImports) {
            val afterColon = raw.removePrefix("package:")
            val slashIdx = afterColon.indexOf('/')
            val pkgName = if (slashIdx > 0) afterColon.substring(0, slashIdx) else afterColon
            if (pkgName.isNotEmpty() && isValidPackageName(pkgName)) {
                uniquePackages.add(pkgName)
            }
        }

        return mapOf(
                "packageName" to packageName,
                "packages" to uniquePackages.toList(),
                "rawImports" to rawImports.toList().sorted(),
                "error" to null
        )
    }

    private fun extractPackageStrings(
            input: java.io.InputStream,
            needle: ByteArray,
            results: MutableSet<String>,
    ) {
        val chunkSize = 64 * 1024
        val overlap = 256
        val buffer = ByteArray(chunkSize + overlap)
        var carried = 0

        while (true) {
            val read = input.read(buffer, carried, chunkSize)
            if (read <= 0) break
            val available = carried + read

            var searchFrom = 0
            while (searchFrom <= available - needle.size) {
                val pos = indexOfFrom(buffer, available, needle, searchFrom)
                if (pos < 0) break

                val sb = StringBuilder()
                var i = pos
                while (i < available) {
                    val b = buffer[i].toInt() and 0xFF
                    if (b in 0x21..0x7E) {
                        sb.append(b.toChar())
                        i++
                    } else {
                        break
                    }
                }

                val extracted = sb.toString()
                if (extracted.startsWith("package:") &&
                        extracted.contains('/') &&
                        extracted.endsWith(".dart")) {
                    results.add(extracted)
                }

                searchFrom = pos + 1
            }

            val keep = overlap.coerceAtMost(available)
            System.arraycopy(buffer, available - keep, buffer, 0, keep)
            carried = keep
        }
    }

    private fun indexOfFrom(haystack: ByteArray, length: Int, needle: ByteArray, fromIndex: Int): Int {
        if (needle.isEmpty() || needle.size > length - fromIndex) return -1
        val last = length - needle.size
        outer@ for (i in fromIndex..last) {
            for (j in needle.indices) {
                if (haystack[i + j] != needle[j]) continue@outer
            }
            return i
        }
        return -1
    }

    private fun isValidPackageName(name: String): Boolean {
        if (name.isEmpty() || name.length > 100) return false
        for (ch in name) {
            if (ch !in 'a'..'z' && ch !in '0'..'9' && ch != '_') return false
        }
        return true
    }
}
