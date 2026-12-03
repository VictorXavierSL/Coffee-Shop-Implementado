import 'package:flutter/widgets.dart';

import '../coffee_spilled/coffee_spilled.dart';
import '../common/drawing.dart';
import '../common/state_painter.dart';

/// `coffee_spilled_retry_fail` — tentar de novo falhou: a xícara fica de pé (560), balança (800 e
/// 992), tomba (1200) e cai de novo (1600). Prévia 04: `cupRetryFail` e `spillFail` (1,6 s).
class CoffeeSpilledRetryFailPainter extends StatePainter {
  CoffeeSpilledRetryFailPainter({required super.ms, required super.colors});

  @override
  void paint(Canvas canvas, Size size) {
    const c = Curves.easeInOut;
    final tx = StateDrawing.keyframes(ms, [(0, 18), (560, 0), (800, 0), (992, 0), (1200, 4), (1600, 18)], c);
    final ty = StateDrawing.keyframes(ms, [(0, 6), (560, 0), (800, 0), (992, 0), (1200, -6), (1600, 6)], c);
    final rot = StateDrawing.keyframes(ms, [(0, 96), (560, 0), (800, -8), (992, 10), (1200, 18), (1600, 96)], c);
    final spill = StateDrawing.keyframes(ms, [(0, 1), (480, .25), (1200, .25), (1600, 1)], c);
    final op = StateDrawing.keyframes(ms, [(0, 1), (480, .6), (1200, .6), (1600, 1)], c);
    StateDrawing.viewBox(canvas, size, 180, 150, () {
      SpilledScene.paint(canvas, colors, cup: (Offset(tx, ty), rot), spill: spill, spillOpacity: op);
    });
  }
}
