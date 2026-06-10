
class PubPackagesResult {
  const PubPackagesResult({
    required this.packageName,
    required this.packages,
    required this.rawImports,
  });

  final String packageName;

  final List<String> packages;

  final List<String> rawImports;

  factory PubPackagesResult.fromMap(Map<dynamic, dynamic> map) {
    return PubPackagesResult(
      packageName: (map['packageName'] as String?) ?? '',
      packages: ((map['packages'] as List?) ?? [])
          .map((e) => e.toString())
          .toList(),
      rawImports: ((map['rawImports'] as List?) ?? [])
          .map((e) => e.toString())
          .toList(),
    );
  }
}
