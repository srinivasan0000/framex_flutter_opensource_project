import 'package:flutter/services.dart';

import '../domain/app_evidence.dart';
import '../domain/framework_classifier.dart';
import '../domain/framework_type.dart';
import '../domain/installed_app.dart';
import '../domain/manifest_summary.dart';
import '../domain/pub_packages.dart';
import '../domain/rules/framework_definitions.dart';
import '../domain/storage_info.dart';

// Bridge to the native scanner over MethodChannel with an in-memory classification cache.
class AppRepository {
  AppRepository({
    MethodChannel? channel,
    this._classifier = const FrameworkClassifier(),
  }) : _channel = channel ?? const MethodChannel('framex/apps');

  final MethodChannel _channel;
  final FrameworkClassifier _classifier;
  final Map<String, DetectionReport> _detectionCache = {};

  void setCache(String key, DetectionReport report) {
    _detectionCache[key] = report;
  }

  DetectionReport? getCachedReport(InstalledApp app) {
    final key = _cacheKey(app);
    return _detectionCache[key];
  }

  Future<List<InstalledApp>> getInstalledApps({
    required bool includeSystem,
  }) async {
    final raw = await _channel.invokeMethod<List<dynamic>>('getInstalledApps', {
      'includeSystem': includeSystem,
    });
    if (raw == null) return <InstalledApp>[];
    return raw
        .whereType<Map<dynamic, dynamic>>()
        .map((m) => InstalledApp.fromMap(m))
        .toList(growable: false);
  }

  // Query native APK evidence, run the Dart classifier, and cache the result.
  Future<DetectionReport> detectFramework(
    InstalledApp app, {
    bool forceFullScan = false,
  }) async {
    final key = _cacheKey(app);
    final cached = _detectionCache[key];
    if (cached != null && !forceFullScan) return cached;

    final raw = await _channel.invokeMethod<Map<dynamic, dynamic>>(
      'scanEvidence',
      {
        'packageName': app.packageName,
        'forceFullScan': forceFullScan,
        'libCandidates': FrameworkDefinitions.allLibCandidates,
        'markerCandidates': FrameworkDefinitions.allMarkerCandidates,
        'componentCandidates': FrameworkDefinitions.allComponentCandidates,
        'dexPrefixCandidates': FrameworkDefinitions.allDexPrefixCandidates,
      },
    );

    // iOS: framework detection via bundle inspection returns a hint.
    final frameworkHint = raw?['frameworkHint'] as String?;
    if (frameworkHint != null && frameworkHint.isNotEmpty) {
      final type = _frameworkTypeFromHint(frameworkHint);
      final report = DetectionReport(
        primary: FrameworkResult(type: type, confidence: 0.80),
        all: [FrameworkResult(type: type, confidence: 0.80)],
      );
      _detectionCache[key] = report;
      return report;
    }

    if (raw == null || raw['error'] != null) {
      return DetectionReport.unknown;
    }

    final evidence = AppEvidence.fromMap(raw);
    final result = _classifier.classify(evidence);
    _detectionCache[key] = result;
    return result;
  }

  /// Maps iOS bundle-inspection framework hints to [FrameworkType].
  FrameworkType _frameworkTypeFromHint(String hint) {
    switch (hint.toLowerCase()) {
      case 'flutter':
        return FrameworkType.flutter;
      case 'react native':
        return FrameworkType.reactNative;
      case 'unity':
        return FrameworkType.unity;
      default:
        return FrameworkType.unknown;
    }
  }

  Future<Uint8List?> getAppIcon(String packageName) async {
    return await _channel.invokeMethod<Uint8List>('getAppIcon', {
      'packageName': packageName,
    });
  }

  Future<StorageInfo?> getStorageInfo(String packageName) async {
    final raw = await _channel.invokeMethod<Map<dynamic, dynamic>>(
      'getStorageInfo',
      {'packageName': packageName},
    );
    if (raw == null) return null;
    return StorageInfo.fromMap(raw);
  }

  Future<bool> hasUsageAccess() async {
    return await _channel.invokeMethod<bool>('hasUsageAccess') ?? false;
  }

  Future<void> openUsageAccessSettings() async {
    await _channel.invokeMethod<void>('openUsageAccessSettings');
  }

  Future<ManifestSummary?> getManifestSummary(String packageName) async {
    final raw = await _channel.invokeMethod<Map<dynamic, dynamic>>(
      'getManifestSummary',
      {'packageName': packageName},
    );
    if (raw == null || raw['error'] != null) return null;
    return ManifestSummary.fromMap(raw);
  }

  Future<String?> getManifestXml(String packageName) async {
    return _channel.invokeMethod<String>('getManifestXml', {
      'packageName': packageName,
    });
  }

  Future<PubPackagesResult?> extractPubPackages(String packageName) async {
    final raw = await _channel.invokeMethod<Map<dynamic, dynamic>>(
      'extractPubPackages',
      {'packageName': packageName},
    );
    if (raw == null || raw['error'] != null) return null;
    return PubPackagesResult.fromMap(raw);
  }

  Future<void> shareApk(String packageName) async {
    await _channel.invokeMethod<void>('shareApk', {'packageName': packageName});
  }

  Future<Map<dynamic, dynamic>> extractApk({
    required String packageName,
    required bool extractSplits,
    String? customFolderUri,
  }) async {
    final result = await _channel.invokeMethod<Map<dynamic, dynamic>>('extractApk', {
      'packageName': packageName,
      'extractSplits': extractSplits,
      'customFolderUri': customFolderUri,
    });
    return result ?? const {};
  }

  Future<bool> openFolder(String? customFolderUri) async {
    return await _channel.invokeMethod<bool>('openFolder', {
      'customFolderUri': customFolderUri,
    }) ?? false;
  }

  Future<String?> selectCustomFolder() async {
    return await _channel.invokeMethod<String>('selectCustomFolder');
  }

  Future<String?> getCustomFolderUri() async {
    return await _channel.invokeMethod<String>('getCustomFolderUri');
  }

  Future<void> setCustomFolderUri(String? uri) async {
    await _channel.invokeMethod<void>('setCustomFolderUri', {'uri': uri});
  }

  Future<bool> launchApp(String packageName) async {
    return await _channel.invokeMethod<bool>('launchApp', {'packageName': packageName}) ?? false;
  }

  Future<void> uninstallApp(String packageName) async {
    await _channel.invokeMethod<void>('uninstallApp', {'packageName': packageName});
  }

  Future<void> openAppSettings(String packageName) async {
    await _channel.invokeMethod<void>('openAppSettings', {'packageName': packageName});
  }

  Future<void> openPlayStore(String packageName) async {
    await _channel.invokeMethod<void>('openPlayStore', {'packageName': packageName});
  }

  Future<void> launchUrl(String url) async {
    await _channel.invokeMethod<void>('launchUrl', {'url': url});
  }

  Future<void> shareText(String text, {String? title}) async {
    await _channel.invokeMethod<void>('shareText', {'text': text, 'title': title});
  }

  Future<String> getThemeMode() async {
    return await _channel.invokeMethod<String>('getThemeMode') ?? 'dark';
  }

  Future<void> setThemeMode(String themeMode) async {
    await _channel.invokeMethod<void>('setThemeMode', {'themeMode': themeMode});
  }

  String _cacheKey(InstalledApp app) => '${app.packageName}@${app.versionCode}';
}
