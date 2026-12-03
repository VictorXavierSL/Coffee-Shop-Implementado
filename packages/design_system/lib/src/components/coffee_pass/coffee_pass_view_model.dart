import 'package:flutter/widgets.dart';

import '../../animations/animation_timeline.dart';

/// Dados de uma passagem do café pela tela (spec 003 A5, T009).
@immutable
class CoffeePassViewModel {
  const CoffeePassViewModel({
    required this.timeline,
    required this.coveredMark,
    this.onCovered,
    this.onDone,
  });

  /// `coffee_pass` (1900 ms) ou a saída do pagamento (800 ms).
  final AnimationTimeline timeline;

  /// Marco em que a tela atual está toda coberta (a cena troca o conteúdo por baixo aqui).
  final String coveredMark;

  /// A tela está coberta: troque o conteúdo (o destino aparece quando a borda de trás passar).
  final VoidCallback? onCovered;

  /// A passagem terminou e o destino está à mostra.
  final VoidCallback? onDone;
}
