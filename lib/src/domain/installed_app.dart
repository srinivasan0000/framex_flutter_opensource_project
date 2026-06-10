import 'framework_type.dart';

class InstalledApp {
  const InstalledApp({
    required this.packageName,
    required this.appName,
    required this.versionName,
    required this.versionCode,
    required this.isSystemApp,
    required this.apkPath,
    this.apkSizeBytes = 0,
    this.firstInstallTime,
    this.lastUpdateTime,
    this.minSdk,
    this.targetSdk,
    this.framework,
    this.hasSplits = false,
  });

  final String packageName;
  final String appName;
  final String versionName;
  final int versionCode;
  final bool isSystemApp;
  final String apkPath;
  final bool hasSplits;

  final int apkSizeBytes;
  final DateTime? firstInstallTime;
  final DateTime? lastUpdateTime;
  final int? minSdk;
  final int? targetSdk;

  final FrameworkResult? framework;

  String get versionLabel {
    final name = versionName.isEmpty ? '?' : versionName;
    return '$name ($versionCode)';
  }

  int? get daysSinceUpdate {
    final ref = lastUpdateTime ?? firstInstallTime;
    if (ref == null) return null;
    return DateTime.now().difference(ref).inDays;
  }

  factory InstalledApp.fromMap(Map<dynamic, dynamic> map) {
    DateTime? toDate(Object? v) {
      if (v is int && v > 0) {
        return DateTime.fromMillisecondsSinceEpoch(v);
      }
      return null;
    }

    return InstalledApp(
      packageName: (map['packageName'] as String?) ?? '',
      appName: (map['appName'] as String?) ?? '',
      versionName: (map['versionName'] as String?) ?? '',
      versionCode: (map['versionCode'] as num?)?.toInt() ?? 0,
      isSystemApp: (map['isSystemApp'] as bool?) ?? false,
      apkPath: (map['apkPath'] as String?) ?? '',
      apkSizeBytes: (map['apkSizeBytes'] as num?)?.toInt() ?? 0,
      firstInstallTime: toDate(map['firstInstallTime']),
      lastUpdateTime: toDate(map['lastUpdateTime']),
      minSdk: (map['minSdk'] as num?)?.toInt(),
      targetSdk: (map['targetSdk'] as num?)?.toInt(),
      hasSplits: (map['hasSplits'] as bool?) ?? false,
    );
  }

  InstalledApp copyWith({FrameworkResult? framework}) {
    return InstalledApp(
      packageName: packageName,
      appName: appName,
      versionName: versionName,
      versionCode: versionCode,
      isSystemApp: isSystemApp,
      apkPath: apkPath,
      apkSizeBytes: apkSizeBytes,
      firstInstallTime: firstInstallTime,
      lastUpdateTime: lastUpdateTime,
      minSdk: minSdk,
      targetSdk: targetSdk,
      framework: framework ?? this.framework,
      hasSplits: hasSplits,
    );
  }
}
