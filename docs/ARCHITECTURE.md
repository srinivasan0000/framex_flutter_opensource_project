# FrameX — Architecture & Flow

FrameX is an **Android-only** Flutter app that lists installed applications and
detects the UI/build framework each one was made with (Flutter, React Native,
Unity, Xamarin/.NET MAUI, Cordova/Ionic/Capacitor, NativeScript, game engines,
or native Kotlin/Java), along with the version name and build number
(`versionCode`).

> iOS is out of scope: its sandbox forbids enumerating other installed apps or
> reading their binaries.

---

## 1. High-level layers

```
┌───────────────────────────────────────────────────────────────┐
│ Presentation (Flutter / Riverpod)                              │
│   AppListPage ─ AppDetailPage ─ FrameworkBadge ─ AppIcon       │
└───────────────▲───────────────────────────────────────────────┘
                │ watches providers
┌───────────────┴───────────────────────────────────────────────┐
│ State (Riverpod providers)                                     │
│   installedAppsProvider · filteredAppsProvider                 │
│   frameworkProvider(app) · appIconProvider(pkg) · settings     │
└───────────────▲───────────────────────────────────────────────┘
                │ calls
┌───────────────┴───────────────────────────────────────────────┐
│ Data (AppRepository)                                           │
│   MethodChannel bridge  +  in-memory cache (pkg@versionCode)   │
└───────────────▲───────────────────────────────────────────────┘
                │ MethodChannel "framex/apps"
┌───────────────┴───────────────────────────────────────────────┐
│ Domain (pure Dart, no Flutter/Android deps)                    │
│   InstalledApp · AppEvidence · FrameworkType/Result            │
│   DetectionReport · FrameworkClassifier                        │
└───────────────▲───────────────────────────────────────────────┘
                │ classifies evidence
┌───────────────┴───────────────────────────────────────────────┐
│ Native (Kotlin) — AppScanner, MainActivity & Helpers          │
│   Package metadata, Zip inspection, SAF, APK operations       │
└───────────────────────────────────────────────────────────────┘
```

The guiding principle: **Kotlin is a dumb scanner, Dart is the brain.**
Native code only collects compact *evidence*; all framework decision logic lives
in pure Dart so it is unit-testable and can be changed without recompiling the
native layer.

---

## 2. Source layout

| Path | Responsibility |
|------|----------------|
| `android/.../framex/AppScanner.kt` | Facade interface encapsulating and delegating scanning and operations |
| `android/.../framex/AppMetadataScanner.kt` | Enters package manager list, storage statistics, and checks usage access |
| `android/.../framex/AppEvidenceExtractor.kt` | Opens APK as a zip, extracts native libraries, components, manifest, icons, and pub packages |
| `android/.../framex/AppOperationsHandler.kt` | Handles APK/Split-APK extraction, Storage Access Framework (SAF) trees, uninstallation, sharing, and launch |
| `android/.../framex/MainActivity.kt` | Registers the `framex/apps` MethodChannel, offloads work asynchronously to a thread pool |
| `lib/src/domain/installed_app.dart` | `InstalledApp` model + map parsing |
| `lib/src/domain/app_evidence.dart` | `AppEvidence` (native libs + markers) |
| `lib/src/domain/framework_type.dart` | `FrameworkType` enum, `FrameworkResult`, `DetectionReport` |
| `lib/src/domain/framework_classifier.dart` | Weighted scoring engine (see DETECTION.md) |
| `lib/src/data/app_repository.dart` | Channel bridge + detection/icon caches |
| `lib/src/presentation/providers/app_providers.dart` | Riverpod providers |
| `lib/src/presentation/pages/` | `AppListPage`, `AppDetailPage` |
| `lib/src/presentation/widgets/` | `FrameworkBadge`, `AppIcon` |
| `test/framework_classifier_test.dart` | Classifier unit tests |

---

## 3. End-to-end flow

### 3.1 Listing apps

```mermaid
sequenceDiagram
    participant UI as AppListPage
    participant P as installedAppsProvider
    participant R as AppRepository
    participant C as MethodChannel
    participant K as AppScanner (Kotlin)

    UI->>P: watch(filteredAppsProvider)
    P->>R: getInstalledApps(includeSystem)
    R->>C: invoke "getInstalledApps"
    C->>K: getInstalledApps(includeSystem)
    K->>K: PackageManager.getInstalledPackages()
    K-->>C: List<Map> (metadata only, no APK scan)
    C-->>R: raw maps
    R-->>P: List<InstalledApp> (sorted by name)
    P-->>UI: AsyncValue<List<InstalledApp>>
```

The list call is intentionally cheap — it returns only metadata (name, package,
`versionName`, `versionCode`, system flag, SDK levels, timestamps). No APK is
opened yet, so the list renders fast even with hundreds of apps.

### 3.2 Detecting a framework (Isolate & Dual-Scanning Architecture)

To maximize scrolling smoothness and ensure a locked 120fps UI, FrameX uses a **Dual-Scanning & Preloading Architecture**:

1. **Background Isolate Preloading**:
   - As soon as the app list is loaded, a dedicated **background Dart Isolate** is spawned (`Isolate.spawn`) on a separate CPU core.
   - The background isolate utilizes a `RootIsolateToken` and `BackgroundIsolateBinaryMessenger` to directly communicate with the native platform channels off the main UI thread.
   - It runs a parallel preloader queue with a concurrency limit of `4` to concurrently scan APKs.
   - All Map parsing, object instantiation (`AppEvidence`/`DetectionReport`), and CPU-bound classification calculations are processed in this background isolate, completely shielding the main isolate from GC spikes.
   - Results are streamed back to the main thread via a `SendPort` to populate Riverpod's cache, and any visible list items instantly update their badges.

2. **Dual-Scanning Strategy**:
   - **Fast Lazy Scan** (List & Preload): In the preloader isolate, `scanEvidence` is called with `forceFullScan = false` (default). In Kotlin, the scanner runs an ultra-fast surface pass of ZIP entries and `AndroidManifest.xml` components. If strong signatures (e.g. `libflutter.so`, `ReactActivity`) are found, **it completely skips the heavy DEX byte-stream search**. This reduces scan time from **~200ms to ~2ms per app** (a 100x speedup), allowing 150+ apps to preload in under a second!
   - **Full Deep Scan** (Detail Page): When the user taps a row to open `AppDetailPage`, a full scan is silently triggered in the background by calling `detectFramework(app, forceFullScan: true)`. This forces a complete scan including DEX byte-stream searching to calculate the absolute maximum, "proper" confidence score. Once completed, the cache is updated and the UI seamlessly updates without a loading screen.

### 3.3 Icons

`appIconProvider(packageName)` lazily asks Kotlin for the launcher icon as PNG
bytes, cached in-memory in the repository.

---

## 4. Threading & performance

- **Dedicated Preloader Isolate**: All preloading and framework analysis is offloaded to a separate Dart isolate, protecting the main UI thread from serialization overhead.
- **Parallel Native Scanner**: Kotlin uses a fixed thread pool of 4 threads (`Executors.newFixedThreadPool(4)`) to process APK scanning in parallel.
- **Lazy DEX Scanning**: In Kotlin, byte-stream searching inside multi-DEX files is deferred as a fallback only when surface signatures (libraries, markers, manifest) are missing, resulting in a 100x speedup for standard apps.
- **Session-level De-duplication**: The UI tracks deep-scanned apps using a `fullScanTrackerProvider` to guarantee that deep background scans run exactly once per app key per session.
- **Immediate Cancellation**: If the user modifies active filters or triggers a new list load, the previous preloading isolate is instantly terminated (`isolate.kill()`), immediately reclaiming all threads, memory, and channel resources.

---

## 5. Data models

```dart
InstalledApp {
  packageName, appName, versionName, versionCode (build number),
  isSystemApp, apkPath, firstInstallTime, lastUpdateTime, minSdk, targetSdk,
  framework?  // optional cached DetectionReport-derived result
}

AppEvidence {
  packageName,
  nativeLibs: Set<String>,  // e.g. { "libflutter.so", "libapp.so" }
  markers:    Set<String>,  // e.g. { "assets/flutter_assets/" }
}

FrameworkResult { type, confidence (0–1), signals[], subInfo? }

DetectionReport {
  primary: FrameworkResult,
  all: List<FrameworkResult>,   // sorted by confidence
  secondary, isHybrid           // derived
}
```

See **DETECTION.md** for how evidence becomes a `DetectionReport`.

---

## 6. Android permissions & prompts

- **`QUERY_ALL_PACKAGES`**: Declared so the app can enumerate every installed package. This is a sensitive permission on Google Play and must be justified at submission; alternatively a scoped `<queries>` manifest can be used at the cost of visibility.
- **Usage Access special permission**: Required to query the system `StorageStatsManager` for full install size breakdowns (app code, user data, and cache sizes).
- **Startup Permission Dialog**:
  - When opening the app, `AppListPage` checks if the permission is granted.
  - If missing and not skipped in this session, a beautifully styled dialog is shown to request the permission, providing an explicit offline safety guarantee ("This app is completely offline...").
  - A **Skip** option allows the user to dismiss the prompt, which is cached in-memory using `hasSkippedUsageAccessPromptProvider` to suppress future prompts on this run.
  - **WidgetsBindingObserver Integration**: The app monitors system lifecycle state changes. When the user returns to the app from the system settings screen, the permission provider is automatically invalidated to re-verify the state and update the UI instantly without needing a manual app restart.

---

## 7. Release Signing Configuration

Release signing configuration details and developer instructions are located in the private [docs/SECRETS.md](file:///Volumes/EXT%20PRO/al/framex/docs/SECRETS.md) file, which is kept out of public version control.

