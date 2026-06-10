# FrameX — APK Extraction & Management

This document details the architecture and APIs for FrameX's APK and Split-APK extraction, Storage Access Framework (SAF) configuration, and system shortcuts.

---

## 1. Architecture Overview

```mermaid
graph TD
    UI[AppDetailPage / Bottom Sheet] -->|Riverpod Notifier| Prov[customFolderUriProvider]
    UI -->|MethodChannel: framex/apps| Repo[AppRepository]
    Repo -->|AppScanner Facade| Handler[AppOperationsHandler.kt]
    Handler -->|Writes| MediaStore[MediaStore API: /Downloads/FrameX]
    Handler -->|Writes| SAF[Storage Access Framework DocumentFile]
```

### Storage Capabilities
- **Legacy (Android 9-)**: Writes to `/Downloads/FrameX` using `WRITE_EXTERNAL_STORAGE` permission.
- **Scoped Storage (Android 10+)**: Streams APKs directly into `/Downloads/FrameX` via `MediaStore.Downloads` without storage permission prompts.
- **Custom Folder (All APIs)**: Prompts user via Storage Access Framework (`ACTION_OPEN_DOCUMENT_TREE`), persisting tree URI permissions for future extractions.

---

## 2. Split APKs & Share Optimization

1. **Split Detection**: Native code checks `info.splitSourceDirs`. If present, FrameX allows packaging splits as an `.apks` zipped bundle.
2. **Zero-Compression ZIP Optimization**: Since constituent APKs are already compressed, FrameX packages the `.apks` bundle using **zero compression** (`java.util.zip.Deflater.NO_COMPRESSION`) and a **64KB chunk buffer**, lowering execution time from **30+ seconds to under a second**.
3. **Direct Share**: Copies base APKs to the private cache under `cacheDir/shared_apks/packageName.apk` to preserve descriptive filenames during share sheet exports, avoiding generic `base.apk` naming.

---

## 3. Platform Channel Bridge

Dart calls native functions through the MethodChannel `framex/apps`.

### 3.1 Interface Specification

```dart
abstract class AppRepository {
  Future<bool> launchApp(String packageName);
  Future<void> openAppSettings(String packageName);
  Future<void> openPlayStore(String packageName);
  Future<void> uninstallApp(String packageName);
  Future<void> shareApk(String packageName);
  Future<String?> selectCustomFolder();
  Future<String?> getCustomFolderUri();
  Future<void> setCustomFolderUri(String? uri);
  
  /// Extracts the base APK or zipped dynamic split-APKs bundle.
  Future<Map<String, dynamic>> extractApk({
    required String packageName,
    required bool extractSplits,
    String? customFolderUri,
  });
}
```

### 3.2 State Management
The SAF directory state is reactively managed by `customFolderUriProvider` (extending `Notifier<String?>` in [app_providers.dart](file:///Volumes/EXT%20PRO/al/framex/lib/src/presentation/providers/app_providers.dart)). The UI listens to this state to dynamically display current export directories and handle directory resets.

---

## 4. UI UX Controls

- **Action Bar**: Provides quick shortcuts to Open, Play Store, System Settings, or Uninstall the app.
- **M3 Bottom Sheet**: Contains toggle actions for splits extraction, share actions, and custom folder configurations.
- **Mount Checks**: All asynchronous operations enforce `!context.mounted` guards to ensure view stability during navigation.
- **Scoped Storage Safety**: Direct "Open Path" deep-linking is omitted to prevent device-specific intent crashes and security blocks.
