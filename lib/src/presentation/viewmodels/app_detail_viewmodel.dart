import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../domain/installed_app.dart';
import '../providers/app_providers.dart';

class AppDetailState {
  const AppDetailState({
    this.isExtracting = false,
    this.extractionResult,
    this.extractionError,
  });

  final bool isExtracting;
  final Map<dynamic, dynamic>? extractionResult;
  final String? extractionError;

  AppDetailState copyWith({
    bool? isExtracting,
    Map<dynamic, dynamic>? extractionResult,
    String? extractionError,
  }) {
    return AppDetailState(
      isExtracting: isExtracting ?? this.isExtracting,
      extractionResult: extractionResult ?? this.extractionResult,
      extractionError: extractionError ?? this.extractionError,
    );
  }
}

class AppDetailViewModel extends Notifier<AppDetailState> {
  AppDetailViewModel(this.app);

  final InstalledApp app;

  @override
  AppDetailState build() {
    return const AppDetailState();
  }

  void triggerDeepScan() {
    final key = '${app.packageName}@${app.versionCode}';
    final tracker = ref.read(fullScanTrackerProvider);

    if (!tracker.contains(key)) {

      ref.read(fullScanTrackerProvider.notifier).state = {
        ...tracker,
        key,
      };

      Future.microtask(() async {
        try {
          await ref.read(appRepositoryProvider).detectFramework(app, forceFullScan: true);
          ref.invalidate(frameworkProvider(app));
        } catch (_) {

          ref.read(fullScanTrackerProvider.notifier).state =
              ref.read(fullScanTrackerProvider).where((k) => k != key).toSet();
        }
      });
    }
  }

  Future<void> performExtraction({
    required bool extractSplits,
    String? customFolderUri,
    required void Function(String fileName, String path) onSuccess,
    required void Function(String error) onFailure,
  }) async {
    state = state.copyWith(isExtracting: true, extractionError: null, extractionResult: null);

    try {
      final result = await ref.read(appRepositoryProvider).extractApk(
        packageName: app.packageName,
        extractSplits: extractSplits,
        customFolderUri: customFolderUri,
      );

      if (result['success'] == true) {
        final filename = result['fileName'] as String;
        final path = result['path'] as String;
        state = state.copyWith(isExtracting: false, extractionResult: result);
        onSuccess(filename, path);
      } else {
        final error = result['error'] as String? ?? 'unknown_error';
        state = state.copyWith(isExtracting: false, extractionError: error);
        onFailure(error);
      }
    } catch (e) {
      state = state.copyWith(isExtracting: false, extractionError: e.toString());
      onFailure(e.toString());
    }
  }

  Future<void> shareApk(void Function(String err) onError) async {
    try {
      await ref.read(appRepositoryProvider).shareApk(app.packageName);
    } catch (e) {
      onError(e.toString());
    }
  }

  Future<bool> launchApp() async {
    return ref.read(appRepositoryProvider).launchApp(app.packageName);
  }

  Future<void> openPlayStore() async {
    await ref.read(appRepositoryProvider).openPlayStore(app.packageName);
  }

  Future<void> openAppSettings() async {
    await ref.read(appRepositoryProvider).openAppSettings(app.packageName);
  }
}

final appDetailViewModelProvider =
    NotifierProvider.family<AppDetailViewModel, AppDetailState, InstalledApp>(
  AppDetailViewModel.new,
);
