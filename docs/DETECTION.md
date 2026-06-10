# FrameX — Framework Detection Engine

This document details how FrameX detects and classifies the framework of installed Android applications.

---

## 1. Core Signature Table

The native scanner (`AppScanner.kt` / `AppEvidenceExtractor.kt`) inspects the base APK and split APKs for libraries (`.so`), asset markers, binary AndroidManifest components, and DEX package descriptors.

| Framework | Key Native Libraries (`lib/*.so`) | Asset / Manifest / DEX Markers |
|---|---|---|
| **Flutter** | `libflutter.so`, `libapp.so` | `assets/flutter_assets/`, `Lio/flutter/` (DEX) |
| **React Native** | `libreactnativejni.so`, `libreactnative.so` | `assets/index.android.bundle`, `libhermes.so`, `libjsc.so`, `Lcom/facebook/react/` (DEX) |
| **Unity** | `libil2cpp.so`, `libunity.so`, `libmono.so` | `unity default resources`, `globalgamemanagers`, `assets/bin/data/`, `Lcom/unity3d/` (DEX) |
| **Xamarin / MAUI** | `libmonodroid.so`, `libxamarin-app.so`, `libnet[6-9]-android.so` | `assemblies/`, `mono.MonoRuntimeProvider`, `Lmono/android/` (DEX) |
| **NativeScript** | `libNativeScript.so` | `Lcom/tns/` (DEX) |
| **Capacitor** | — | `assets/capacitor.config.json`, `Lcom/getcapacitor/` (DEX) |
| **Cordova** | — | `assets/www/cordova.js`, `Lorg/apache/cordova/` (DEX) |
| **Ionic** | — | `assets/www/` (WebView fallback) |
| **Unreal** | `libUnreal.so`, `libUE4.so`, `libUE5.so` | — |
| **Cocos2d-x** | `libcocos2djs.so`, `libcocos2dcpp.so`, `libcocos.so` | `Lorg/cocos2dx/` (DEX) |
| **Godot** | `libgodot_android.so` | `Lorg/godotengine/` (DEX) |
| **Defold** | `libdefold.so` | — |
| **Qt** | `libQt5Core.so`, `libQt6Core.so` | `Lorg/qtproject/` (DEX) |
| **Kivy** | `libpython3.so`, `libSDL2.so` | `Lorg/kivy/` (DEX) |
| **Native (Fallback)**| — | `androidx.compose` (Jetpack Compose), `kotlin/` |

---

## 2. Decision Logic & Scoring Math

The pure Dart classifier ([framework_classifier.dart](file:///Volumes/EXT%20PRO/al/framex/lib/src/domain/framework_classifier.dart)) uses a weighted, signal-based scoring model. For each framework, matched signals combine using a **probabilistic OR**:

$$\text{confidence} = 1 - \prod_{i}\bigl(1 - w_i\bigr)$$

- **Rule**: A framework is declared active if combined confidence $\ge 0.50$.
- **Collapsing**: WebView-based overlap families (Capacitor, Cordova, Ionic) collapse to the single strongest match to prevent redundant badges.
- **Hybrid Support**: Multiple active frameworks (excluding native fallback) are reported as secondary frameworks inside `DetectionReport.secondary`.

---

## 3. Dual-Scanning Optimization

1. **Fast Lazy Scan** (List & Preload): Checked via `forceFullScan = false`. The native scanner short-circuits and skips heavy DEX byte-stream scans (~200ms) if strong surface markers (libraries, assets, or manifest) are found, reducing scan time to **~2ms per app**.
2. **Full Deep Scan** (Detail Page): Checked via `forceFullScan = true`. Bypasses short-circuiting to run a deep DEX package verification to reveal obfuscated runtimes and maximize confidence precision.

---

## 4. Contributing (How to update rules)

1. **Add/Edit Signatures**: Open [framework_definitions.dart](file:///Volumes/EXT%20PRO/al/framex/lib/src/domain/rules/framework_definitions.dart) and add libraries (`libCandidates`), assets (`markerCandidates`), components (`componentCandidates`), or DEX prefixes (`dexPrefixCandidates`) to the target framework rule. **Candidates are automatically propagated to Kotlin at runtime.**
2. **Tune Signal Weights**: Modify the weights ($w_i$) inside the framework rule `signals` list. Use high weights ($0.85-0.95$) for unique libraries and lower weights ($0.30-0.60$) for shared resources.
3. **Verify**: Add unit test cases to [framework_classifier_test.dart](file:///Volumes/EXT%20PRO/al/framex/test/framework_classifier_test.dart) and execute `flutter test`.
