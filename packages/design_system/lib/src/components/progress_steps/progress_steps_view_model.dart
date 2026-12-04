import 'package:flutter/foundation.dart';

/// Estado de uma barra (016 FR-002).
enum ProgressStepState { full, current, empty }

@immutable
class ProgressStep {
  const ProgressStep(this.label, this.state);
  final String label;
  final ProgressStepState state;
}

/// Barras do pedido: 5 na entrega, 3 na retirada (016).
@immutable
class ProgressStepsViewModel {
  const ProgressStepsViewModel({required this.steps});
  final List<ProgressStep> steps;

  /// Rótulo da etapa atual (a última cheia quando todas estão cheias).
  String get currentLabel {
    for (final s in steps) {
      if (s.state == ProgressStepState.current) return s.label;
    }
    return steps.lastWhere((s) => s.state == ProgressStepState.full, orElse: () => steps.first).label;
  }
}
