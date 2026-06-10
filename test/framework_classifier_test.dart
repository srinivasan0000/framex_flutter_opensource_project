import 'package:flutter_test/flutter_test.dart';

import 'package:framex/src/domain/app_evidence.dart';
import 'package:framex/src/domain/framework_classifier.dart';
import 'package:framex/src/domain/framework_type.dart';

AppEvidence _evidence({
  Set<String> libs = const {},
  Set<String> markers = const {},
  Set<String> dexPackages = const {},
  Set<String> componentMarkers = const {},
}) {
  return AppEvidence(
    packageName: 'test.pkg',
    nativeLibs: libs,
    markers: markers,
    dexPackages: dexPackages,
    componentMarkers: componentMarkers,
  );
}

void main() {
  const classifier = FrameworkClassifier();

  test('detects Flutter from libflutter.so', () {
    final r = classifier
        .classify(_evidence(libs: {'libflutter.so', 'libapp.so'}))
        .primary;
    expect(r.type, FrameworkType.flutter);
    expect(r.subInfo, 'AOT (release)');
  });

  test('detects Flutter from dex package alone', () {
    final r = classifier
        .classify(_evidence(dexPackages: {'Lio/flutter/'}))
        .primary;
    expect(r.type, FrameworkType.flutter);
  });

  test('detects Flutter from manifest component alone', () {
    final r = classifier
        .classify(
          _evidence(
            componentMarkers: {'io.flutter.embedding.android.FlutterActivity'},
          ),
        )
        .primary;
    expect(r.type, FrameworkType.flutter);
  });

  test('detects React Native from dex package', () {
    final r = classifier
        .classify(_evidence(dexPackages: {'Lcom/facebook/react/'}))
        .primary;
    expect(r.type, FrameworkType.reactNative);
  });

  test(
    'corroborating signals raise Flutter confidence above single signal',
    () {
      final single = classifier
          .classify(_evidence(libs: {'libflutter.so'}))
          .primary;
      final corroborated = classifier
          .classify(
            _evidence(
              libs: {'libflutter.so', 'libapp.so'},
              markers: {'assets/flutter_assets/'},
            ),
          )
          .primary;
      expect(corroborated.confidence, greaterThan(single.confidence));
    },
  );

  test('detects React Native with Hermes', () {
    final r = classifier
        .classify(_evidence(libs: {'libreactnativejni.so', 'libhermes.so'}))
        .primary;
    expect(r.type, FrameworkType.reactNative);
    expect(r.subInfo, 'Hermes engine');
  });

  test('detects Unity IL2CPP', () {
    final r = classifier
        .classify(_evidence(libs: {'libunity.so', 'libil2cpp.so'}))
        .primary;
    expect(r.type, FrameworkType.unity);
    expect(r.subInfo, 'IL2CPP backend');
  });

  test('detects Xamarin from libmonodroid.so', () {
    final r = classifier.classify(_evidence(libs: {'libmonodroid.so'})).primary;
    expect(r.type, FrameworkType.xamarin);
  });

  test('detects .NET MAUI from net runtime lib', () {
    final r = classifier
        .classify(_evidence(libs: {'libnet8-android.so'}))
        .primary;
    expect(r.type, FrameworkType.xamarin);
    expect(r.subInfo, '.NET MAUI / .NET for Android');
  });

  test('detects NativeScript', () {
    final r = classifier
        .classify(_evidence(libs: {'libNativeScript.so'}))
        .primary;
    expect(r.type, FrameworkType.nativeScript);
  });

  test('Capacitor wins over generic web assets and collapses the family', () {
    final report = classifier.classify(
      _evidence(markers: {'assets/capacitor.config.json', 'assets/www/'}),
    );
    expect(report.primary.type, FrameworkType.capacitor);
    expect(report.all.where((r) => r.type == FrameworkType.ionic), isEmpty);
  });

  test('detects Cordova', () {
    final r = classifier
        .classify(_evidence(markers: {'assets/www/cordova.js', 'assets/www/'}))
        .primary;
    expect(r.type, FrameworkType.cordova);
  });

  test('detects Godot', () {
    final r = classifier
        .classify(_evidence(libs: {'libgodot_android.so'}))
        .primary;
    expect(r.type, FrameworkType.godot);
  });

  test('detects Qt 6', () {
    final r = classifier.classify(_evidence(libs: {'libQt6Core.so'})).primary;
    expect(r.type, FrameworkType.qt);
    expect(r.subInfo, 'Qt 6');
  });

  test('falls back to native with Compose', () {
    final r = classifier
        .classify(_evidence(markers: {'androidx.compose'}))
        .primary;
    expect(r.type, FrameworkType.nativeAndroid);
    expect(r.subInfo, 'Jetpack Compose UI');
  });

  test('falls back to native when no evidence', () {
    final r = classifier.classify(_evidence()).primary;
    expect(r.type, FrameworkType.nativeAndroid);
  });

  test('reports hybrid app embedding Flutter inside React Native', () {
    final report = classifier.classify(
      _evidence(
        libs: {'libreactnativejni.so', 'libhermes.so', 'libflutter.so'},
      ),
    );
    expect(report.isHybrid, isTrue);
    final types = report.all.map((r) => r.type).toSet();
    expect(
      types,
      containsAll([FrameworkType.reactNative, FrameworkType.flutter]),
    );
  });

  test('single-framework app is not flagged as hybrid', () {
    final report = classifier.classify(_evidence(libs: {'libflutter.so'}));
    expect(report.isHybrid, isFalse);
  });

  // --- Unity Ads SDK disambiguation tests ---

  test('libunity.so alone does NOT clear the threshold', () {
    // libunity.so at 0.45 weight should not exceed the 0.50 threshold.
    // This is the key fix: the Unity Ads SDK ships libunity.so, and it must
    // not be enough on its own to classify an app as a Unity game.
    final report = classifier.classify(_evidence(libs: {'libunity.so'}));
    expect(report.primary.type, isNot(FrameworkType.unity));
    expect(report.primary.type, FrameworkType.nativeAndroid);
  });

  test('native app with Unity Ads SDK is NOT classified as Unity', () {
    // Alarmy scenario: has libunity.so (from ads SDK) and Unity manifest
    // component + DEX classes, but no engine-exclusive signals.
    final report = classifier.classify(_evidence(
      libs: {'libunity.so'},
      markers: {'assets/unityads/'},
      componentMarkers: {'com.unity3d.player.UnityPlayerActivity'},
      dexPackages: {'Lcom/unity3d/'},
    ));
    expect(report.primary.type, isNot(FrameworkType.unity));
    expect(report.primary.type, FrameworkType.nativeAndroid);
  });

  test('native app with all Unity Ads SDK signals but no engine data is native', () {
    // Even with every ambiguous Unity signal present, the absence of
    // engine-exclusive signals + presence of the ads marker should suppress
    // Unity detection via the dampening step.
    final report = classifier.classify(_evidence(
      libs: {'libunity.so'},
      componentMarkers: {'com.unity3d.player.UnityPlayerActivity'},
      dexPackages: {'Lcom/unity3d/'},
    ));
    // Without engine-exclusive libs or markers, confidence from ambiguous
    // signals alone (0.45, 0.40, 0.35) should still not produce a convincing
    // Unity result, but even if it exceeds threshold, the dampener removes it.
    expect(report.primary.type, isNot(FrameworkType.unity));
  });

  test('real Unity game with libil2cpp.so IS classified as Unity', () {
    final report = classifier.classify(_evidence(
      libs: {'libunity.so', 'libil2cpp.so'},
      markers: {'assets/bin/data/', 'unity default resources'},
      componentMarkers: {'com.unity3d.player.UnityPlayerActivity'},
    ));
    expect(report.primary.type, FrameworkType.unity);
    expect(report.primary.confidence, greaterThan(0.9));
    expect(report.primary.subInfo, 'IL2CPP backend');
  });

  test('real Unity game with Mono backend IS classified as Unity', () {
    final report = classifier.classify(_evidence(
      libs: {'libunity.so', 'libmono.so'},
      markers: {'assets/bin/data/', 'globalgamemanagers'},
      componentMarkers: {'com.unity3d.player.UnityPlayerActivity'},
    ));
    expect(report.primary.type, FrameworkType.unity);
  });

  test('Unity IL2CPP still works correctly with new weights', () {
    // Regression check for the original "detects Unity IL2CPP" test.
    final r = classifier
        .classify(_evidence(libs: {'libunity.so', 'libil2cpp.so'}))
        .primary;
    expect(r.type, FrameworkType.unity);
    expect(r.subInfo, 'IL2CPP backend');
  });

  test('Unity with engine-exclusive markers has very high confidence', () {
    final r = classifier.classify(_evidence(
      libs: {'libunity.so', 'libil2cpp.so'},
      markers: {
        'assets/bin/data/',
        'assets/bin/data/managed/',
        'unity default resources',
        'globalgamemanagers',
      },
      componentMarkers: {'com.unity3d.player.UnityPlayerActivity'},
      dexPackages: {'Lcom/unity3d/'},
    )).primary;
    expect(r.type, FrameworkType.unity);
    // With all signals firing, confidence should be very high.
    expect(r.confidence, greaterThan(0.99));
  });

  // --- Phase 2: Framework Detection Hardening tests ---

  test('libpython3.so alone does NOT classify as Kivy', () {
    final report = classifier.classify(_evidence(libs: {'libpython3.so'}));
    expect(report.primary.type, isNot(FrameworkType.kivy));
    expect(report.primary.type, FrameworkType.nativeAndroid);
  });

  test('Kivy with SDL2 is correctly classified', () {
    final report = classifier.classify(_evidence(
      libs: {'libpython3.so', 'libSDL2.so'},
    ));
    expect(report.primary.type, FrameworkType.kivy);
    // Combined confidence: 1 - (1 - 0.40) * (1 - 0.80) = 1 - 0.60 * 0.20 = 0.88
    expect(report.primary.confidence, closeTo(0.88, 0.01));
    expect(report.primary.subInfo, 'Python (Kivy / BeeWare)');
  });

  test('assets/www/ alone does NOT classify as Ionic', () {
    final report = classifier.classify(_evidence(markers: {'assets/www/'}));
    expect(report.primary.type, isNot(FrameworkType.ionic));
    expect(report.primary.type, FrameworkType.nativeAndroid);
  });

  test('Cordova DEX signal alone does NOT classify as Cordova', () {
    final report = classifier.classify(_evidence(dexPackages: {'Lorg/apache/cordova/'}));
    expect(report.primary.type, isNot(FrameworkType.cordova));
    expect(report.primary.type, FrameworkType.nativeAndroid);
  });

  test('assemblies/ alone does NOT classify as Xamarin', () {
    final report = classifier.classify(_evidence(markers: {'assemblies/'}));
    expect(report.primary.type, isNot(FrameworkType.xamarin));
    expect(report.primary.type, FrameworkType.nativeAndroid);
  });

  test('Cordova with cordova.js is correctly classified', () {
    final report = classifier.classify(_evidence(
      markers: {'assets/www/cordova.js', 'assets/www/'},
      dexPackages: {'Lorg/apache/cordova/'},
    ));
    expect(report.primary.type, FrameworkType.cordova);
    // Combined confidence: 1 - (1-0.90)*(1-0.45) = 1 - 0.10*0.55 = 0.945
    expect(report.primary.confidence, closeTo(0.945, 0.001));
  });
}
