import 'package:flutter/widgets.dart';

import '../common/drawing.dart';
import '../common/state_painter.dart';
import '../state_animation_id.dart';

/// `order_cancelled` (017 R7) — xícara com carinha triste que tomba devagar e derrama (sem a
/// queda do `coffee_spilled`). Marcos: appears 0 · tips 600 · spill_starts 900 · puddle_full 1800 ·
/// message 2000. ViewBox 130 × 130.
class OrderCancelledPainter extends StatePainter {
  OrderCancelledPainter({required super.ms, required super.colors});

  static final t = StateAnimationId.orderCancelled.timeline;

  @override
  void paint(Canvas canvas, Size size) {
    StateDrawing.viewBox(canvas, size, 130, 130, () {
      final tip = StateDrawing.keyframes(ms, [(t.msOf('tips').toDouble(), 0), (t.msOf('spill_starts').toDouble(), 70)], Curves.easeInOut);
      final puddle = StateDrawing.keyframes(ms, [(t.msOf('spill_starts').toDouble(), 0), (t.msOf('puddle_full').toDouble(), 1)], Curves.easeOut);
      final appear = StateDrawing.keyframes(ms, [(0, 0), (300, 1)]);
      if (puddle > 0) {
        canvas.drawOval(Rect.fromCenter(center: const Offset(84, 116), width: 70 * puddle, height: 10 * puddle),
            StateDrawing.fill(colors.coffee));
      }
      StateDrawing.transformed(canvas, origin: const Offset(88, 112), degrees: tip, draw: () {
        final cup = StateDrawing.cupBody(left: 38, right: 88, top: 62, wallBottom: 100, r: 12);
        canvas.drawPath(cup, StateDrawing.fill(colors.porcelain.withValues(alpha: appear)));
        canvas.drawPath(cup, StateDrawing.stroke(colors.porcelainLine.withValues(alpha: appear), 3));
        canvas.drawPath(StateDrawing.cupHandle(x: 88, top: 70, reach: 12, height: 18),
            StateDrawing.stroke(colors.porcelainLine.withValues(alpha: appear), 3));
        final face = StateDrawing.stroke(colors.coffeeDeep.withValues(alpha: appear), 3, cap: StrokeCap.round);
        canvas.drawCircle(const Offset(55, 78), 2, StateDrawing.fill(colors.coffeeDeep.withValues(alpha: appear)));
        canvas.drawCircle(const Offset(71, 78), 2, StateDrawing.fill(colors.coffeeDeep.withValues(alpha: appear)));
        // Boca triste.
        canvas.drawPath(
            Path()
              ..moveTo(55, 92)
              ..quadraticBezierTo(63, 86, 71, 92),
            face);
      });
    });
  }
}
