import 'dart:async';
import 'dart:isolate';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/app_repository.dart';
import '../../domain/app_evidence.dart';
import '../../domain/framework_classifier.dart';
import '../../domain/framework_type.dart';
import '../../domain/installed_app.dart';
import '../../domain/manifest_summary.dart';
import '../../domain/pub_packages.dart';
import '../../domain/storage_info.dart';
import '../../domain/rules/framework_definitions.dart';

final appRepositoryProvider = Provider<AppRepository>((ref) {
  return AppRepository();
});

final installedAppsProvider = FutureProvider.family<List<InstalledApp>, bool>((ref, includeSystem) async {
  final repo = ref.watch(appRepositoryProvider);
  final apps = await repo.getInstalledApps(includeSystem: includeSystem);
  apps.sort(
    (a, b) => a.appName.toLowerCase().compareTo(b.appName.toLowerCase()),
  );

  unawaited(Future.microtask(() {
    ref.read(frameworkPreloaderProvider.notifier).preload(apps);
  }));

  return apps;
});

final frameworkProvider = FutureProvider.family<DetectionReport, InstalledApp>((
  ref,
  app,
) async {
  final repo = ref.watch(appRepositoryProvider);
  return repo.detectFramework(app);
});

final appIconProvider = FutureProvider.family<Uint8List?, String>((
  ref,
  packageName,
) async {
  final repo = ref.watch(appRepositoryProvider);
  return repo.getAppIcon(packageName);
});

final usageAccessProvider = FutureProvider<bool>((ref) async {
  final repo = ref.watch(appRepositoryProvider);
  return repo.hasUsageAccess();
});

final storageInfoProvider = FutureProvider.family<StorageInfo?, String>((
  ref,
  packageName,
) async {
  final repo = ref.watch(appRepositoryProvider);
  return repo.getStorageInfo(packageName);
});

final manifestSummaryProvider = FutureProvider.family<ManifestSummary?, String>(
  (ref, packageName) async {
    final repo = ref.watch(appRepositoryProvider);
    return repo.getManifestSummary(packageName);
  },
);

final manifestXmlProvider = FutureProvider.family<String?, String>((
  ref,
  packageName,
) async {
  final repo = ref.watch(appRepositoryProvider);
  return repo.getManifestXml(packageName);
});

final pubPackagesProvider =
    FutureProvider.family<PubPackagesResult?, String>((ref, packageName) async {
  final repo = ref.watch(appRepositoryProvider);
  return repo.extractPubPackages(packageName);
});

class FrameworkPreloadState {
  const FrameworkPreloadState({
    this.isRunning = false,
    this.scannedCount = 0,
    this.totalCount = 0,
  });

  final bool isRunning;
  final int scannedCount;
  final int totalCount;

  FrameworkPreloadState copyWith({
    bool? isRunning,
    int? scannedCount,
    int? totalCount,
  }) {
    return FrameworkPreloadState(
      isRunning: isRunning ?? this.isRunning,
      scannedCount: scannedCount ?? this.scannedCount,
      totalCount: totalCount ?? this.totalCount,
    );
  }
}

class _PreloadParams {
  final RootIsolateToken token;
  final List<InstalledApp> apps;
  final SendPort progressSendPort;

  _PreloadParams({
    required this.token,
    required this.apps,
    required this.progressSendPort,
  });
}

class _PreloadResult {
  final String packageName;
  final int versionCode;
  final DetectionReport report;

  _PreloadResult(this.packageName, this.versionCode, this.report);
}

// Manages background isolate preloading queue for framework classification.
class FrameworkPreloader extends Notifier<FrameworkPreloadState> {
  Isolate? _isolate;
  ReceivePort? _receivePort;
  bool _cancelFallback = false;

  @override
  FrameworkPreloadState build() {
    ref.onDispose(() {
      _disposeIsolate();
    });
    return const FrameworkPreloadState();
  }

  // Spawns a background isolate to scan APKs concurrently off the main thread.
  void preload(List<InstalledApp> apps) async {
    cancel();

    if (apps.isEmpty) {
      state = const FrameworkPreloadState();
      return;
    }

    state = FrameworkPreloadState(
      isRunning: true,
      scannedCount: 0,
      totalCount: apps.length,
    );

    final token = RootIsolateToken.instance;
    if (token == null) {
      _preloadFallback(apps);
      return;
    }

    _receivePort = ReceivePort();
    final params = _PreloadParams(
      token: token,
      apps: apps,
      progressSendPort: _receivePort!.sendPort,
    );

    try {
      _isolate = await Isolate.spawn(_preloadIsolateEntry, params);

      _receivePort!.listen((message) {
        if (message == null) {

          state = state.copyWith(isRunning: false);
          cancel();
        } else if (message is _PreloadResult) {
          final key = '${message.packageName}@${message.versionCode}';
          

          ref.read(appRepositoryProvider).setCache(key, message.report);

          try {
            final app = apps.firstWhere(
              (a) => a.packageName == message.packageName && a.versionCode == message.versionCode,
            );
            ref.invalidate(frameworkProvider(app));
          } catch (_) {

          }

          state = state.copyWith(
            scannedCount: state.scannedCount + 1,
          );
        }
      });
    } catch (_) {
      _preloadFallback(apps);
    }
  }

  void _preloadFallback(List<InstalledApp> apps) async {
    _cancelFallback = false;
    var index = 0;
    const concurrency = 4;

    Future<void> worker() async {
      while (index < apps.length && !_cancelFallback) {
        final currentApp = apps[index++];
        try {
          await ref.read(frameworkProvider(currentApp).future);
        } catch (_) {}

        if (_cancelFallback) break;

        state = state.copyWith(
          scannedCount: state.scannedCount + 1,
        );
      }
    }

    final workers = List.generate(concurrency, (_) => worker());
    await Future.wait(workers);

    if (!_cancelFallback) {
      state = state.copyWith(isRunning: false);
    }
  }

  void _disposeIsolate() {
    _isolate?.kill(priority: Isolate.beforeNextEvent);
    _isolate = null;
    _receivePort?.close();
    _receivePort = null;
    _cancelFallback = true;
  }

  void cancel() {
    _disposeIsolate();
    state = const FrameworkPreloadState();
  }
}

// Background isolate entry point executing concurrent platform scanning tasks.
void _preloadIsolateEntry(_PreloadParams params) async {
  final token = params.token;
  BackgroundIsolateBinaryMessenger.ensureInitialized(token);

  const channel = MethodChannel('framex/apps');
  const classifier = FrameworkClassifier();
  final apps = params.apps;

  var index = 0;
  const concurrency = 4;

  Future<void> worker() async {
    while (index < apps.length) {
      final app = apps[index++];
      try {
        final raw = await channel.invokeMethod<Map<dynamic, dynamic>>(
          'scanEvidence',
          {
            'packageName': app.packageName,
            'libCandidates': FrameworkDefinitions.allLibCandidates,
            'markerCandidates': FrameworkDefinitions.allMarkerCandidates,
            'componentCandidates': FrameworkDefinitions.allComponentCandidates,
            'dexPrefixCandidates': FrameworkDefinitions.allDexPrefixCandidates,
          },
        );

        if (raw == null || raw['error'] != null) {
          params.progressSendPort.send(
            _PreloadResult(app.packageName, app.versionCode, DetectionReport.unknown),
          );
        } else {
          final evidence = AppEvidence.fromMap(raw);
          final result = classifier.classify(evidence);
          params.progressSendPort.send(
            _PreloadResult(app.packageName, app.versionCode, result),
          );
        }
      } catch (_) {
        params.progressSendPort.send(
          _PreloadResult(app.packageName, app.versionCode, DetectionReport.unknown),
        );
      }
    }
  }

  final workers = List.generate(concurrency, (_) => worker());
  await Future.wait(workers);

  params.progressSendPort.send(null);
}

final frameworkPreloaderProvider =
    NotifierProvider<FrameworkPreloader, FrameworkPreloadState>(FrameworkPreloader.new);

class UsageAccessPromptNotifier extends Notifier<bool> {
  @override
  bool build() => false;

  @override
  set state(bool value) => super.state = value;
}

final hasSkippedUsageAccessPromptProvider = NotifierProvider<UsageAccessPromptNotifier, bool>(
  UsageAccessPromptNotifier.new,
);

class FullScanTrackerNotifier extends Notifier<Set<String>> {
  @override
  Set<String> build() => {};

  @override
  set state(Set<String> value) => super.state = value;
}

final fullScanTrackerProvider = NotifierProvider<FullScanTrackerNotifier, Set<String>>(
  FullScanTrackerNotifier.new,
);

class CustomFolderUriNotifier extends Notifier<String?> {
  @override
  String? build() {
    _load();
    return null;
  }

  void _load() async {
    final repo = ref.read(appRepositoryProvider);
    state = await repo.getCustomFolderUri();
  }

  Future<void> selectAndSetFolder() async {
    final repo = ref.read(appRepositoryProvider);
    final uri = await repo.selectCustomFolder();
    if (uri != null) {
      await repo.setCustomFolderUri(uri);
      state = uri;
    }
  }

  Future<void> clearFolder() async {
    final repo = ref.read(appRepositoryProvider);
    await repo.setCustomFolderUri(null);
    state = null;
  }
}

final customFolderUriProvider = NotifierProvider<CustomFolderUriNotifier, String?>(
  CustomFolderUriNotifier.new,
);

class ThemeModeNotifier extends Notifier<ThemeMode> {
  @override
  ThemeMode build() {
    _load();
    return ThemeMode.dark;
  }

  void _load() async {
    final repo = ref.read(appRepositoryProvider);
    final modeStr = await repo.getThemeMode();
    switch (modeStr) {
      case 'light':
        state = ThemeMode.light;
        break;
      case 'dark':
        state = ThemeMode.dark;
        break;
      default:
        state = ThemeMode.dark;
        break;
    }
  }

  Future<void> setThemeMode(ThemeMode mode) async {
    state = mode;
    String modeStr = 'dark';
    if (mode == ThemeMode.light) modeStr = 'light';
    if (mode == ThemeMode.dark) modeStr = 'dark';
    final repo = ref.read(appRepositoryProvider);
    await repo.setThemeMode(modeStr);
  }
}

final themeModeProvider = NotifierProvider<ThemeModeNotifier, ThemeMode>(
  ThemeModeNotifier.new,
);
