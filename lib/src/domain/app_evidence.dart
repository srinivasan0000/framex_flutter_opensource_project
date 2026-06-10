
class AppEvidence {
  const AppEvidence({
    required this.packageName,
    required this.nativeLibs,
    required this.markers,
    this.dexPackages = const {},
    this.componentMarkers = const {},
  });

  final String packageName;

  final Set<String> nativeLibs;

  final Set<String> markers;

  final Set<String> dexPackages;

  final Set<String> componentMarkers;

  factory AppEvidence.fromMap(Map<dynamic, dynamic> map) {
    Set<String> setOf(String key) =>
        ((map[key] as List?) ?? const []).map((e) => e.toString()).toSet();
    return AppEvidence(
      packageName: (map['packageName'] as String?) ?? '',
      nativeLibs: setOf('nativeLibs'),
      markers: setOf('markers'),
      dexPackages: setOf('dexPackages'),
      componentMarkers: setOf('componentMarkers'),
    );
  }

  bool hasLib(String name) =>
      nativeLibs.any((l) => l.toLowerCase() == name.toLowerCase());

  bool hasMarker(String needle) {
    final lower = needle.toLowerCase();
    return markers.any((m) => m.toLowerCase() == lower);
  }

  bool hasDexPackage(String prefix) {
    final lower = prefix.toLowerCase();
    return dexPackages.any((d) => d.toLowerCase() == lower);
  }

  bool hasComponent(String name) {
    final lower = name.toLowerCase();
    return componentMarkers.any((c) => c.toLowerCase() == lower);
  }

  bool get hasUnityAdsOnly {
    final hasUnityLib = hasLib('libunity.so');
    if (!hasUnityLib) return false;

    final hasEngineExclusive = hasLib('libil2cpp.so') ||
        hasLib('libmono.so') ||
        hasMarker('unity default resources') ||
        hasMarker('globalgamemanagers') ||
        hasMarker('assets/bin/data/managed/');

    return !hasEngineExclusive;
  }
}
