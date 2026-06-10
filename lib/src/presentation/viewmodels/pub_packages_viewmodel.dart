import 'package:flutter_riverpod/flutter_riverpod.dart';

class PubPackagesState {
  const PubPackagesState({
    this.isSearching = false,
    this.searchQuery = '',
    this.expandedPackages = const {},
  });

  final bool isSearching;
  final String searchQuery;
  final Set<String> expandedPackages;

  PubPackagesState copyWith({
    bool? isSearching,
    String? searchQuery,
    Set<String>? expandedPackages,
  }) {
    return PubPackagesState(
      isSearching: isSearching ?? this.isSearching,
      searchQuery: searchQuery ?? this.searchQuery,
      expandedPackages: expandedPackages ?? this.expandedPackages,
    );
  }
}

class PubPackagesViewModel extends Notifier<PubPackagesState> {
  PubPackagesViewModel(this.packageName);

  final String packageName;

  @override
  PubPackagesState build() {
    return const PubPackagesState();
  }

  void setSearching(bool searching) {
    state = state.copyWith(isSearching: searching);
    if (!searching) {
      clearSearch();
    }
  }

  void setSearchQuery(String query) {
    state = state.copyWith(searchQuery: query);
  }

  void clearSearch() {
    state = state.copyWith(searchQuery: '');
  }

  void toggleExpandPackage(String packageName) {
    final updated = {...state.expandedPackages};
    if (updated.contains(packageName)) {
      updated.remove(packageName);
    } else {
      updated.add(packageName);
    }
    state = state.copyWith(expandedPackages: updated);
  }
}

final pubPackagesViewModelProvider =
    NotifierProvider.family<PubPackagesViewModel, PubPackagesState, String>(
  PubPackagesViewModel.new,
);
