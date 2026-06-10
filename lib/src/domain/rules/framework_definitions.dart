import '../app_evidence.dart';
import '../framework_type.dart';
import 'framework_rule.dart';

bool _hermes(AppEvidence e) =>
    e.hasLib('libhermes.so') || e.hasLib('libhermes-executor-release.so');

bool _jsc(AppEvidence e) =>
    e.hasLib('libjsc.so') || e.hasLib('libjscexecutor.so');

bool _dotnet(AppEvidence e) =>
    e.hasLib('libnet6-android.so') ||
    e.hasLib('libnet7-android.so') ||
    e.hasLib('libnet8-android.so') ||
    e.hasLib('libnet9-android.so');

class FrameworkDefinitions {
  const FrameworkDefinitions._();

  static final FrameworkRule flutterRule = FrameworkRule(
    type: FrameworkType.flutter,
    libCandidates: ['libflutter.so', 'libapp.so'],
    markerCandidates: ['assets/flutter_assets/'],
    componentCandidates: [
      'io.flutter.embedding.android.FlutterActivity',
      'io.flutter.app.FlutterApplication',
    ],
    dexPrefixCandidates: ['Lio/flutter/'],
    signals: [
      Signal('libflutter.so', 0.90, (e) => e.hasLib('libflutter.so')),
      Signal('assets/flutter_assets/', 0.85, (e) => e.hasMarker('assets/flutter_assets/')),
      Signal('libapp.so (AOT)', 0.35, (e) => e.hasLib('libapp.so')),
      Signal(
        'FlutterActivity (manifest)',
        0.80,
        (e) => e.hasComponent('io.flutter.embedding.android.FlutterActivity'),
      ),
      Signal('Lio/flutter/ (dex)', 0.80, (e) => e.hasDexPackage('Lio/flutter/')),
    ],
    subInfo: (e) => e.hasLib('libapp.so') ? 'AOT (release)' : 'JIT (debug)',
  );

  static final FrameworkRule reactNativeRule = FrameworkRule(
    type: FrameworkType.reactNative,
    libCandidates: [
      'libreactnativejni.so',
      'libhermes.so',
      'libhermes-executor-release.so',
      'libjsc.so',
      'libjscexecutor.so',
      'libreactnative.so',
    ],
    markerCandidates: ['assets/index.android.bundle'],
    componentCandidates: [
      'com.facebook.react.ReactActivity',
      'com.facebook.react.ReactApplication',
    ],
    dexPrefixCandidates: ['Lcom/facebook/react/'],
    signals: [
      Signal('libreactnativejni.so', 0.90, (e) => e.hasLib('libreactnativejni.so')),
      Signal('libreactnative.so', 0.85, (e) => e.hasLib('libreactnative.so')),
      Signal('index.android.bundle', 0.70, (e) => e.hasMarker('assets/index.android.bundle')),
      const Signal('libhermes.so', 0.45, _hermes),
      const Signal('libjsc.so', 0.35, _jsc),
      Signal(
        'ReactActivity (manifest)',
        0.70,
        (e) => e.hasComponent('com.facebook.react.ReactActivity'),
      ),
      Signal('Lcom/facebook/react/ (dex)', 0.55, (e) => e.hasDexPackage('Lcom/facebook/react/')),
    ],
    subInfo: (e) => _hermes(e) ? 'Hermes engine' : (_jsc(e) ? 'JSC engine' : null),
  );

  static final FrameworkRule unityRule = FrameworkRule(
    type: FrameworkType.unity,
    libCandidates: ['libunity.so', 'libil2cpp.so', 'libmono.so'],
    markerCandidates: [
      'assets/bin/data/',
      'assets/bin/data/managed/',
      'unity default resources',
      'globalgamemanagers',
      'assets/unityads/',
    ],
    componentCandidates: [
      'com.unity3d.player.UnityPlayerActivity',
      'com.unity3d.services.ads.UnityAdsService',
    ],
    dexPrefixCandidates: ['Lcom/unity3d/'],
    signals: [
      Signal('libunity.so', 0.45, (e) => e.hasLib('libunity.so')),
      Signal('libil2cpp.so', 0.90, (e) => e.hasLib('libil2cpp.so')),
      Signal('assets/bin/Data/', 0.60, (e) => e.hasMarker('assets/bin/data/')),
      Signal('libmono.so', 0.35, (e) => e.hasLib('libmono.so')),
      Signal(
        'UnityPlayerActivity (manifest)',
        0.40,
        (e) => e.hasComponent('com.unity3d.player.UnityPlayerActivity'),
      ),
      Signal('Lcom/unity3d/ (dex)', 0.35, (e) => e.hasDexPackage('Lcom/unity3d/')),
      Signal('unity default resources', 0.80, (e) => e.hasMarker('unity default resources')),
      Signal('globalgamemanagers', 0.80, (e) => e.hasMarker('globalgamemanagers')),
      Signal('assets/bin/Data/Managed/', 0.75, (e) => e.hasMarker('assets/bin/data/managed/')),
    ],
    subInfo: (e) => e.hasLib('libil2cpp.so') ? 'IL2CPP backend' : 'Mono backend',
  );

  static final FrameworkRule xamarinRule = FrameworkRule(
    type: FrameworkType.xamarin,
    libCandidates: [
      'libmonodroid.so',
      'libmonosgen-2.0.so',
      'libxamarin-app.so',
      'libxa-internal-api.so',
      'libnet6-android.so',
      'libnet7-android.so',
      'libnet8-android.so',
      'libnet9-android.so',
    ],
    markerCandidates: ['assemblies/'],
    componentCandidates: ['mono.MonoRuntimeProvider'],
    dexPrefixCandidates: ['Lmono/android/', 'Lcrc64'],
    signals: [
      Signal('libmonodroid.so', 0.90, (e) => e.hasLib('libmonodroid.so')),
      Signal('libxamarin-app.so', 0.85, (e) => e.hasLib('libxamarin-app.so')),
      Signal('libmonosgen-2.0.so', 0.60, (e) => e.hasLib('libmonosgen-2.0.so')),
      const Signal('.NET runtime lib', 0.85, _dotnet),
      Signal('assemblies/', 0.45, (e) => e.hasMarker('assemblies/')),
      Signal(
        'MonoRuntimeProvider (manifest)',
        0.70,
        (e) => e.hasComponent('mono.MonoRuntimeProvider'),
      ),
      Signal('Lmono/android/ (dex)', 0.65, (e) => e.hasDexPackage('Lmono/android/')),
    ],
    subInfo: (e) => _dotnet(e) ? '.NET MAUI / .NET for Android' : 'Xamarin (Mono)',
  );

  static final FrameworkRule nativeScriptRule = FrameworkRule(
    type: FrameworkType.nativeScript,
    libCandidates: ['libNativeScript.so'],
    componentCandidates: ['com.tns.NativeScriptApplication'],
    dexPrefixCandidates: ['Lcom/tns/'],
    signals: [
      Signal('libNativeScript.so', 0.95, (e) => e.hasLib('libNativeScript.so')),
      Signal('Lcom/tns/ (dex)', 0.70, (e) => e.hasDexPackage('Lcom/tns/')),
    ],
  );

  static final FrameworkRule capacitorRule = FrameworkRule(
    type: FrameworkType.capacitor,
    markerCandidates: ['assets/capacitor.config.json', 'assets/public/'],
    componentCandidates: ['com.getcapacitor.BridgeActivity'],
    dexPrefixCandidates: ['Lcom/getcapacitor/'],
    signals: [
      Signal('capacitor.config.json', 0.90, (e) => e.hasMarker('assets/capacitor.config.json')),
      Signal('assets/public/', 0.45, (e) => e.hasMarker('assets/public/')),
      Signal(
        'BridgeActivity (manifest)',
        0.70,
        (e) => e.hasComponent('com.getcapacitor.BridgeActivity'),
      ),
      Signal('Lcom/getcapacitor/ (dex)', 0.70, (e) => e.hasDexPackage('Lcom/getcapacitor/')),
    ],
  );

  static final FrameworkRule cordovaRule = FrameworkRule(
    type: FrameworkType.cordova,
    markerCandidates: ['assets/www/cordova.js'],
    componentCandidates: ['org.apache.cordova.CordovaActivity'],
    dexPrefixCandidates: ['Lorg/apache/cordova/'],
    signals: [
      Signal('assets/www/cordova.js', 0.90, (e) => e.hasMarker('assets/www/cordova.js')),
      Signal(
        'CordovaActivity (manifest)',
        0.65,
        (e) => e.hasComponent('org.apache.cordova.CordovaActivity'),
      ),
      Signal('Lorg/apache/cordova/ (dex)', 0.45, (e) => e.hasDexPackage('Lorg/apache/cordova/')),
    ],
  );

  static final FrameworkRule ionicRule = FrameworkRule(
    type: FrameworkType.ionic,
    markerCandidates: ['assets/www/'],
    signals: [
      Signal('assets/www/', 0.40, (e) => e.hasMarker('assets/www/')),
    ],
    subInfo: (_) => 'WebView-based hybrid',
  );

  static final FrameworkRule unrealRule = FrameworkRule(
    type: FrameworkType.unreal,
    libCandidates: ['libUnreal.so', 'libUE4.so', 'libUE5.so'],
    signals: [
      Signal(
        'libUnreal.so',
        0.95,
        (e) => e.hasLib('libUnreal.so') || e.hasLib('libUE4.so') || e.hasLib('libUE5.so'),
      ),
    ],
  );

  static final FrameworkRule cocos2dRule = FrameworkRule(
    type: FrameworkType.cocos2d,
    libCandidates: ['libcocos2djs.so', 'libcocos2dcpp.so', 'libcocos.so'],
    dexPrefixCandidates: ['Lorg/cocos2dx/'],
    signals: [
      Signal(
        'libcocos*.so',
        0.90,
        (e) => e.hasLib('libcocos2djs.so') || e.hasLib('libcocos2dcpp.so') || e.hasLib('libcocos.so'),
      ),
      Signal('Lorg/cocos2dx/ (dex)', 0.65, (e) => e.hasDexPackage('Lorg/cocos2dx/')),
    ],
  );

  static final FrameworkRule godotRule = FrameworkRule(
    type: FrameworkType.godot,
    libCandidates: ['libgodot_android.so'],
    componentCandidates: ['org.godotengine.godot.Godot'],
    dexPrefixCandidates: ['Lorg/godotengine/'],
    signals: [
      Signal('libgodot_android.so', 0.95, (e) => e.hasLib('libgodot_android.so')),
      Signal('Lorg/godotengine/ (dex)', 0.70, (e) => e.hasDexPackage('Lorg/godotengine/')),
    ],
  );

  static final FrameworkRule defoldRule = FrameworkRule(
    type: FrameworkType.defold,
    libCandidates: ['libdefold.so'],
    signals: [
      Signal('libdefold.so', 0.90, (e) => e.hasLib('libdefold.so')),
    ],
  );

  static final FrameworkRule qtRule = FrameworkRule(
    type: FrameworkType.qt,
    libCandidates: ['libQt5Core.so', 'libQt6Core.so'],
    dexPrefixCandidates: ['Lorg/qtproject/'],
    signals: [
      Signal('libQt5Core.so', 0.90, (e) => e.hasLib('libQt5Core.so')),
      Signal('libQt6Core.so', 0.90, (e) => e.hasLib('libQt6Core.so')),
      Signal('Lorg/qtproject/ (dex)', 0.65, (e) => e.hasDexPackage('Lorg/qtproject/')),
    ],
    subInfo: (e) => e.hasLib('libQt6Core.so') ? 'Qt 6' : 'Qt 5',
  );

  static final FrameworkRule kivyRule = FrameworkRule(
    type: FrameworkType.kivy,
    libCandidates: ['libpython3.so', 'libmain.so', 'libSDL2.so'],
    dexPrefixCandidates: ['Lorg/kivy/'],
    signals: [
      Signal('libpython3.so', 0.40, (e) => e.hasLib('libpython3.so')),
      Signal('libSDL2.so', 0.80, (e) => e.hasLib('libSDL2.so')),
      Signal('Lorg/kivy/ (dex)', 0.70, (e) => e.hasDexPackage('Lorg/kivy/')),
    ],
    subInfo: (_) => 'Python (Kivy / BeeWare)',
  );

  static const FrameworkRule nativeAndroidRule = FrameworkRule(
    type: FrameworkType.nativeAndroid,
    markerCandidates: ['androidx.compose', 'kotlin/kotlin.kotlin_builtins'],
    signals: [],
  );

  static final List<FrameworkRule> allRules = [
    flutterRule,
    reactNativeRule,
    unityRule,
    xamarinRule,
    nativeScriptRule,
    capacitorRule,
    cordovaRule,
    ionicRule,
    unrealRule,
    cocos2dRule,
    godotRule,
    defoldRule,
    qtRule,
    kivyRule,
    nativeAndroidRule,
  ];

  static final List<String> allLibCandidates =
      allRules.expand((r) => r.libCandidates).toSet().toList()..sort();

  static final List<String> allMarkerCandidates =
      allRules.expand((r) => r.markerCandidates).toSet().toList()..sort();

  static final List<String> allComponentCandidates =
      allRules.expand((r) => r.componentCandidates).toSet().toList()..sort();

  static final List<String> allDexPrefixCandidates =
      allRules.expand((r) => r.dexPrefixCandidates).toSet().toList()..sort();
}
