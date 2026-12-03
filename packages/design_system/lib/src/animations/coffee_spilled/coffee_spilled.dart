import 'package:flutter/widgets.dart';

import '../../foundations/app_color_tokens.dart';
import '../common/drawing.dart';
import '../common/state_painter.dart';
import '../state_animation_id.dart';

/// `coffee_spilled` — algo deu errado: a xícara cai (bate em 1152), tomba (1440), as gotas saltam
/// (1620), o café derrama (1728) e a poça fica completa (2592). Prévia 04: `cupDrop` (3,6 s),
/// `spillGrow` e `dropFly`, com os mesmos percentuais.
class CoffeeSpilledPainter extends StatePainter {
  CoffeeSpilledPainter({required super.ms, required super.colors});

  static final t = StateAnimationId.coffeeSpilled.timeline;

  /// Duração do `cupDrop` da prévia; os marcos são percentuais dela.
  static const cycle = 3600.0;

  @override
  void paint(Canvas canvas, Size size) {
    const curve = Cubic(0.5, 0, 0.6, 1);
    double p(double pct) => cycle * pct;
    final tx = StateDrawing.keyframes(ms, [(0, 0), (p(.32), 0), (p(.40), 4), (p(.55), 18)], curve);
    final ty = StateDrawing.keyframes(ms, [(0, -80), (p(.32), 0), (p(.40), -6), (p(.55), 6)], curve);
    final rot = StateDrawing.keyframes(ms, [(0, 0), (p(.32), 0), (p(.40), 18), (p(.55), 96)], curve);
    final spill = StateDrawing.keyframes(ms, [(0, 0), (p(.48), 0), (p(.72), 1)], Curves.easeOut);
    // `dropFly`: aparecem em 45–58 % e somem até a poça ficar completa.
    final end = t.msOf('puddle_full').toDouble();
    final dropOp = StateDrawing.keyframes(ms, [(0, 0), (p(.45), 0), (p(.58), 1), (end, 0)], Curves.easeOut);
    final dropMove = StateDrawing.keyframes(ms, [(p(.45), 0), (end, 1)], Curves.easeOut);
    StateDrawing.viewBox(canvas, size, 180, 150, () {
      SpilledScene.paint(canvas, colors,
          cup: (Offset(tx, ty), rot), spill: spill, spillOpacity: spill, drops: (dropOp, dropMove));
    });
  }
}

/// Cena da xícara derramada da prévia (viewBox 180 × 150), usada também na recuperação e na
/// falha da recuperação.
abstract final class SpilledScene {
  /// Posição tombada final (`translate(18px, 6px) rotate(96deg)`).
  static const tipped = (Offset(18, 6), 96.0);
  static const upright = (Offset.zero, 0.0);

  /// Origem do giro: 70 % × 100 % da caixa da xícara (x 55–127, y 76–126).
  static const origin = Offset(105.4, 126);

  static void paint(
    Canvas canvas,
    AppColorTokens c, {
    required (Offset, double) cup,
    required double spill,
    double spillOpacity = 1,
    (double, double) drops = (0, 0),
  }) {
    canvas.drawLine(const Offset(10, 129), const Offset(170, 129), StateDrawing.stroke(c.border, 3, cap: StrokeCap.round));
    if (spill > 0 && spillOpacity > 0) {
      StateDrawing.transformed(canvas, origin: const Offset(104, 128), scaleX: spill, draw: () {
        canvas.drawOval(Rect.fromCenter(center: const Offset(150, 128), width: 92, height: 14),
            StateDrawing.fill(c.coffee.withValues(alpha: spillOpacity.clamp(0.0, 1.0))));
      });
    }
    final (op, move) = drops;
    if (op > 0) {
      final paint = StateDrawing.fill(c.coffee.withValues(alpha: op.clamp(0.0, 1.0)));
      canvas.drawCircle(Offset(118 + 30 * move, 104 - 18 * move), 4, paint);
      canvas.drawCircle(Offset(124 + 30 * move, 110 - 18 * move), 3, paint);
    }
    final (offset, degrees) = cup;
    StateDrawing.transformed(canvas, origin: origin, translate: offset, degrees: degrees, draw: () {
      final body = StateDrawing.cupBody(left: 55, right: 111, top: 78, wallBottom: 104, r: 22);
      canvas.drawPath(body, StateDrawing.fill(c.primaryContainer));
      canvas.drawPath(body, StateDrawing.stroke(c.primary, 3));
      canvas.drawPath(StateDrawing.cupHandle(x: 111, top: 86, reach: 6, height: 20), StateDrawing.stroke(c.primary, 5));
      canvas.drawOval(Rect.fromCenter(center: const Offset(83, 80), width: 52, height: 8), StateDrawing.fill(c.coffee));
    });
  }
}
