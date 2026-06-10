

class StorageInfo {
  const StorageInfo({
    required this.appBytes,
    required this.dataBytes,
    required this.cacheBytes,
    required this.totalBytes,
  });

  final int appBytes;
  final int dataBytes;
  final int cacheBytes;
  final int totalBytes;

  factory StorageInfo.fromMap(Map<dynamic, dynamic> map) {
    int v(String k) => (map[k] as num?)?.toInt() ?? 0;
    return StorageInfo(
      appBytes: v('appBytes'),
      dataBytes: v('dataBytes'),
      cacheBytes: v('cacheBytes'),
      totalBytes: v('totalBytes'),
    );
  }
}
