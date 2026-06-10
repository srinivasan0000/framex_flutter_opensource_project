import 'dart:ui';

enum FrameworkType {
  flutter('Flutter', Color(0xFF02569B)),
  reactNative('React Native', Color(0xFF61DAFB)),
  unity('Unity', Color(0xFF222C37)),
  xamarin('Xamarin / .NET MAUI', Color(0xFF512BD4)),
  capacitor('Capacitor', Color(0xFF119EFF)),
  cordova('Cordova / PhoneGap', Color(0xFFE8E8E8)),
  ionic('Ionic', Color(0xFF3880FF)),
  nativeScript('NativeScript', Color(0xFF65ADF1)),
  qt('Qt', Color(0xFF41CD52)),
  unreal('Unreal Engine', Color(0xFF0E1128)),
  cocos2d('Cocos2d-x', Color(0xFF55C2E1)),
  godot('Godot', Color(0xFF478CBF)),
  kivy('Kivy', Color(0xFF2980B9)),
  defold('Defold', Color(0xFFE30000)),
  nativeAndroid('Native (Kotlin / Java)', Color(0xFF3DDC84)),
  unknown('Unknown', Color(0xFF9E9E9E));

  const FrameworkType(this.displayName, this.color);

  final String displayName;
  final Color color;
}

class FrameworkResult {
  const FrameworkResult({
    required this.type,
    required this.confidence,
    this.signals = const [],
    this.subInfo,
  });

  final FrameworkType type;

  final double confidence;

  final List<String> signals;

  final String? subInfo;

  static const FrameworkResult unknown = FrameworkResult(
    type: FrameworkType.unknown,
    confidence: 0.0,
  );
}

class DetectionReport {
  const DetectionReport({required this.primary, required this.all});

  final FrameworkResult primary;

  final List<FrameworkResult> all;

  List<FrameworkResult> get secondary =>
      all.length <= 1 ? const [] : all.sublist(1);

  bool get isHybrid =>
      all.where((r) => r.type != FrameworkType.nativeAndroid).length > 1;

  static const DetectionReport unknown = DetectionReport(
    primary: FrameworkResult.unknown,
    all: [FrameworkResult.unknown],
  );
}
