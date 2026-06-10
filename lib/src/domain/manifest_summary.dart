
class ManifestSummary {
  const ManifestSummary({
    required this.packageName,
    this.sharedUserId,
    this.permissions = const [],
    this.activities = const [],
    this.services = const [],
    this.receivers = const [],
    this.providers = const [],
    this.metadata = const {},
    this.signingSha256,
  });

  final String packageName;
  final String? sharedUserId;
  final List<String> permissions;
  final List<String> activities;
  final List<String> services;
  final List<String> receivers;
  final List<String> providers;
  final Map<String, String> metadata;
  final String? signingSha256;

  factory ManifestSummary.fromMap(Map<dynamic, dynamic> map) {
    List<String> list(String k) =>
        ((map[k] as List?) ?? const []).map((e) => e.toString()).toList();
    final meta = <String, String>{};
    final rawMeta = map['metadata'];
    if (rawMeta is Map) {
      rawMeta.forEach((k, v) => meta[k.toString()] = v?.toString() ?? '');
    }
    return ManifestSummary(
      packageName: (map['packageName'] as String?) ?? '',
      sharedUserId: map['sharedUserId'] as String?,
      permissions: list('permissions'),
      activities: list('activities'),
      services: list('services'),
      receivers: list('receivers'),
      providers: list('providers'),
      metadata: meta,
      signingSha256: map['signingSha256'] as String?,
    );
  }
}
