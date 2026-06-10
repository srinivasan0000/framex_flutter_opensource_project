import 'app_evidence.dart';
import 'framework_type.dart';
import 'rules/framework_definitions.dart';

// Classifier that scores framework signatures using a weighted probabilistic OR model.
class FrameworkClassifier {
  const FrameworkClassifier();

  static const double _engineThreshold = 0.5;

  // Scores each framework independently by combining matched signal weights.
  DetectionReport classify(AppEvidence e) {
    final results = <FrameworkResult>[];

    final activeRules = FrameworkDefinitions.allRules
        .where((r) => r.type != FrameworkType.nativeAndroid);

    for (final rule in activeRules) {
      final matched = rule.signals.where((s) => s.test(e)).toList();
      if (matched.isEmpty) continue;

      final confidence = _combine(matched.map((s) => s.weight));
      if (confidence < _engineThreshold) continue;

      results.add(
        FrameworkResult(
          type: rule.type,
          confidence: confidence,
          signals: matched.map((s) => s.label).toList(),
          subInfo: rule.subInfo?.call(e),
        ),
      );
    }

    _collapseWebHybrids(results);

    _dampUnityAdsOnly(results, e);

    if (results.isEmpty) {
      final native = _nativeFallback(e);
      return DetectionReport(primary: native, all: [native]);
    }

    results.sort((a, b) => b.confidence.compareTo(a.confidence));
    return DetectionReport(primary: results.first, all: results);
  }

  // Probabilistic OR formula: 1 - ∏(1 - w_i)
  double _combine(Iterable<double> weights) {
    var inverse = 1.0;
    for (final w in weights) {
      inverse *= (1.0 - w.clamp(0.0, 0.999));
    }
    return (1.0 - inverse).clamp(0.0, 0.999);
  }

  // Collapses overlapping WebView wrappers (Capacitor/Cordova/Ionic) to their strongest member.
  void _collapseWebHybrids(List<FrameworkResult> results) {
    const webFamily = {
      FrameworkType.capacitor,
      FrameworkType.cordova,
      FrameworkType.ionic,
    };
    final web = results.where((r) => webFamily.contains(r.type)).toList();
    if (web.length <= 1) return;
    web.sort((a, b) => b.confidence.compareTo(a.confidence));
    final keep = web.first;
    results.removeWhere((r) => webFamily.contains(r.type) && r != keep);
  }

  // Dampens Unity false-positives caused by the presence of the Unity Ads SDK.
  void _dampUnityAdsOnly(List<FrameworkResult> results, AppEvidence e) {
    if (!e.hasUnityAdsOnly) return;
    results.removeWhere((r) => r.type == FrameworkType.unity);
  }

  FrameworkResult _nativeFallback(AppEvidence e) {
    final compose = e.hasMarker('androidx.compose');
    return FrameworkResult(
      type: FrameworkType.nativeAndroid,
      confidence: compose ? 0.7 : 0.5,
      signals: compose ? const ['Jetpack Compose'] : const [],
      subInfo: compose ? 'Jetpack Compose UI' : null,
    );
  }
}
