import 'package:flutter/widgets.dart';

import '../coffee_spilled/coffee_spilled.dart';
import '../common/drawing.dart';
import '../common/state_painter.dart';

/// `coffee_spilled_recover` — tentar de novo deu certo: o café volta para a xícara (0–500), ela
/// se levanta (300–1000) e o café passa pela tela (1000–2900, pelo `CoffeePassTransition`).
/// Prévia 04: `spillBack` (0,5 s, ease-in) e `cupUp` (1 s).
class CoffeeSpilledRecoverPainter extends StatePainter {
  CoffeeSpilledRecoverPainter({required super.ms, required super.colors});

  @override
  void paint(Canvas canvas, Size size) {
    final back = StateDrawing.keyframes(ms, [(0, 1), (500, 0)], Curves.easeIn);
    final up = StateDrawing.keyframes(ms, [(0, 0), (300, 0), (1000, 1)], const Cubic(0.3, 0, 0.3, 1));
    final (o, r) = SpilledScene.tipped;
    StateDrawing.viewBox(canvas, size, 180, 150, () {
      SpilledScene.paint(canvas, colors, cup: (o * (1 - up), r * (1 - up)), spill: back, spillOpacity: back);
    });
  }
}
