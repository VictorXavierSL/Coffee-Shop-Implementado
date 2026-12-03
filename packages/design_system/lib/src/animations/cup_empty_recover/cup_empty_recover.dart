import 'package:flutter/widgets.dart';

import '../common/drawing.dart';
import '../common/state_painter.dart';
import '../cup_empty/cup_empty.dart';
import '../state_animation_id.dart';

/// `cup_empty_recover` — voltar ao cardápio: o café enche o copo (0–900) e o "?" some (0–300);
/// depois o café passa pela tela (900–2800, pelo `CoffeePassTransition`). Prévia 04: `cupFill`.
class CupEmptyRecoverPainter extends StatePainter {
  CupEmptyRecoverPainter({required super.ms, required super.colors});

  static final t = StateAnimationId.cupEmptyRecover.timeline;

  @override
  void paint(Canvas canvas, Size size) {
    final fill = StateDrawing.keyframes(ms, [(0, 0), (t.msOf('cup_full').toDouble(), 1)], const Cubic(0.35, 0, 0.25, 1));
    final q = StateDrawing.keyframes(ms, [(0, 1), (300, 0)], Curves.ease);
    StateDrawing.viewBox(canvas, size, 130, 130, () => EmptyCup.paint(canvas, colors, fill: fill, question: q));
  }
}
