import '../app_evidence.dart';
import '../framework_type.dart';

class Signal {
  const Signal(this.label, this.weight, this.test);

  final String label;

  final double weight;

  final bool Function(AppEvidence) test;
}

class FrameworkRule {
  const FrameworkRule({
    required this.type,
    required this.signals,
    this.subInfo,
    this.libCandidates = const [],
    this.markerCandidates = const [],
    this.componentCandidates = const [],
    this.dexPrefixCandidates = const [],
  });

  final FrameworkType type;

  final List<Signal> signals;

  final String? Function(AppEvidence)? subInfo;

  final List<String> libCandidates;

  final List<String> markerCandidates;

  final List<String> componentCandidates;

  final List<String> dexPrefixCandidates;
}
