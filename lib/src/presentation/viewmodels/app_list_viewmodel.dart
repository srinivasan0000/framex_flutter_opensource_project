import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../domain/framework_type.dart';
import '../../domain/installed_app.dart';
import '../providers/app_providers.dart';

enum AppSort { name, sizeDesc, sizeAsc, recentUpdate }

class AppListState {
  const AppListState({
    required this.isSearching,
    required this.searchQuery,
    required this.includeSystem,
    required this.frameworkFilter,
    required this.sort,
    required this.filteredApps,
  });

  final bool isSearching;
  final String searchQuery;
  final bool includeSystem;
  final FrameworkType? frameworkFilter;
  final AppSort sort;
  final AsyncValue<List<InstalledApp>> filteredApps;

  AppListState copyWith({
    bool? isSearching,
    String? searchQuery,
    bool? includeSystem,
    FrameworkType? frameworkFilter,
    AppSort? sort,
    AsyncValue<List<InstalledApp>>? filteredApps,
  }) {
    return AppListState(
      isSearching: isSearching ?? this.isSearching,
      searchQuery: searchQuery ?? this.searchQuery,
      includeSystem: includeSystem ?? this.includeSystem,
      frameworkFilter: frameworkFilter ?? this.frameworkFilter,
      sort: sort ?? this.sort,
      filteredApps: filteredApps ?? this.filteredApps,
    );
  }
}

class _IsSearchingNotifier extends Notifier<bool> {
  @override
  bool build() => false;

  @override
  set state(bool value) => super.state = value;
}
final _isSearchingProvider = NotifierProvider<_IsSearchingNotifier, bool>(_IsSearchingNotifier.new);

class _SearchQueryNotifier extends Notifier<String> {
  @override
  String build() => '';

  @override
  set state(String value) => super.state = value;
}
final _searchQueryProvider = NotifierProvider<_SearchQueryNotifier, String>(_SearchQueryNotifier.new);

class _IncludeSystemNotifier extends Notifier<bool> {
  @override
  bool build() => false;

  @override
  set state(bool value) => super.state = value;
}
final _includeSystemProvider = NotifierProvider<_IncludeSystemNotifier, bool>(_IncludeSystemNotifier.new);

class _FrameworkFilterNotifier extends Notifier<FrameworkType?> {
  @override
  FrameworkType? build() => null;

  @override
  set state(FrameworkType? value) => super.state = value;
}
final _frameworkFilterProvider = NotifierProvider<_FrameworkFilterNotifier, FrameworkType?>(_FrameworkFilterNotifier.new);

class _AppSortNotifier extends Notifier<AppSort> {
  @override
  AppSort build() => AppSort.name;

  @override
  set state(AppSort value) => super.state = value;
}
final _appSortProvider = NotifierProvider<_AppSortNotifier, AppSort>(_AppSortNotifier.new);

class AppListViewModel extends Notifier<AppListState> {
  @override
  AppListState build() {
    final isSearching = ref.watch(_isSearchingProvider);
    final query = ref.watch(_searchQueryProvider).trim().toLowerCase();
    final includeSystem = ref.watch(_includeSystemProvider);
    final frameworkFilter = ref.watch(_frameworkFilterProvider);
    final sort = ref.watch(_appSortProvider);

    final appsAsync = ref.watch(installedAppsProvider(includeSystem));
    ref.watch(frameworkPreloaderProvider);
    final repo = ref.watch(appRepositoryProvider);

    final filtered = appsAsync.whenData((apps) {
      var list = apps;

      if (query.isNotEmpty) {
        bool matchesApp(InstalledApp a) {
          final name = a.appName.toLowerCase();
          final pkg = a.packageName.toLowerCase();

          if (name.startsWith(query)) return true;
          final nameWords = name.split(RegExp(r'[\s.\-_]+'));
          if (nameWords.any((word) => word.startsWith(query))) return true;

          if (query.length >= 2 && pkg.contains(query)) return true;
          return false;
        }

        final matched = apps.where(matchesApp).toList(growable: true);

        matched.sort((a, b) {
          final aName = a.appName.toLowerCase();
          final bName = b.appName.toLowerCase();
          final aStartsWith = aName.startsWith(query) ? 0 : 1;
          final bStartsWith = bName.startsWith(query) ? 0 : 1;
          if (aStartsWith != bStartsWith) return aStartsWith - bStartsWith;
          return aName.compareTo(bName);
        });

        list = matched;
      }

      if (frameworkFilter != null) {
        list = list.where((a) {
          final cached = repo.getCachedReport(a);
          if (cached == null) return false;
          if (cached.primary.type == frameworkFilter) return true;
          return cached.secondary.any((sec) => sec.type == frameworkFilter);
        }).toList();
      }

      final sorted = [...list];
      switch (sort) {
        case AppSort.name:
          sorted.sort(
            (a, b) => a.appName.toLowerCase().compareTo(b.appName.toLowerCase()),
          );
          break;
        case AppSort.sizeDesc:
          sorted.sort((a, b) => b.apkSizeBytes.compareTo(a.apkSizeBytes));
          break;
        case AppSort.sizeAsc:
          sorted.sort((a, b) => a.apkSizeBytes.compareTo(b.apkSizeBytes));
          break;
        case AppSort.recentUpdate:
          sorted.sort((a, b) {
            final at = a.lastUpdateTime?.millisecondsSinceEpoch ?? 0;
            final bt = b.lastUpdateTime?.millisecondsSinceEpoch ?? 0;
            return bt.compareTo(at);
          });
          break;
      }
      return sorted;
    });

    return AppListState(
      isSearching: isSearching,
      searchQuery: ref.read(_searchQueryProvider),
      includeSystem: includeSystem,
      frameworkFilter: frameworkFilter,
      sort: sort,
      filteredApps: filtered,
    );
  }

  void setSearching(bool searching) {
    ref.read(_isSearchingProvider.notifier).state = searching;
    if (!searching) {
      clearSearch();
    }
  }

  void setSearchQuery(String query) {
    ref.read(_searchQueryProvider.notifier).state = query;
  }

  void clearSearch() {
    ref.read(_searchQueryProvider.notifier).state = '';
  }

  void toggleIncludeSystem() {
    final current = ref.read(_includeSystemProvider);
    ref.read(_includeSystemProvider.notifier).state = !current;
  }

  void setFrameworkFilter(FrameworkType? filter) {
    ref.read(_frameworkFilterProvider.notifier).state = filter;
  }

  void setSort(AppSort sort) {
    ref.read(_appSortProvider.notifier).state = sort;
  }

  Future<void> checkAndPromptUsageAccess(
    void Function() showPrompt,
  ) async {
    final granted = await ref.read(usageAccessProvider.future);
    final skipped = ref.read(hasSkippedUsageAccessPromptProvider);
    if (!granted && !skipped) {
      showPrompt();
    }
  }

  void skipUsageAccessPrompt() {
    ref.read(hasSkippedUsageAccessPromptProvider.notifier).state = true;
  }

  Future<void> grantUsageAccess() async {
    await ref.read(appRepositoryProvider).openUsageAccessSettings();
    ref.invalidate(usageAccessProvider);
  }
}

final appListViewModelProvider =
    NotifierProvider<AppListViewModel, AppListState>(AppListViewModel.new);
