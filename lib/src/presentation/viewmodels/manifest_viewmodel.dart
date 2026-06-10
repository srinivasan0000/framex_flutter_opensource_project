import 'package:flutter_riverpod/flutter_riverpod.dart';

class ManifestState {
  const ManifestState({
    this.summaryQuery = '',
    this.xmlQuery = '',
    this.expandedSections = const {'Permissions'},
  });

  final String summaryQuery;
  final String xmlQuery;
  final Set<String> expandedSections;

  ManifestState copyWith({
    String? summaryQuery,
    String? xmlQuery,
    Set<String>? expandedSections,
  }) {
    return ManifestState(
      summaryQuery: summaryQuery ?? this.summaryQuery,
      xmlQuery: xmlQuery ?? this.xmlQuery,
      expandedSections: expandedSections ?? this.expandedSections,
    );
  }
}

class ManifestViewModel extends Notifier<ManifestState> {
  ManifestViewModel(this.packageName);

  final String packageName;

  @override
  ManifestState build() {
    return const ManifestState();
  }

  void setSummaryQuery(String query) {
    state = state.copyWith(summaryQuery: query);
  }

  void setXmlQuery(String query) {
    state = state.copyWith(xmlQuery: query);
  }

  void toggleExpandSection(String section) {
    final updated = {...state.expandedSections};
    if (updated.contains(section)) {
      updated.remove(section);
    } else {
      updated.add(section);
    }
    state = state.copyWith(expandedSections: updated);
  }

  void forceExpandSection(String section) {
    if (!state.expandedSections.contains(section)) {
      state = state.copyWith(expandedSections: {...state.expandedSections, section});
    }
  }
}

final manifestViewModelProvider =
    NotifierProvider.family<ManifestViewModel, ManifestState, String>(
  ManifestViewModel.new,
);
