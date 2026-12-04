import 'dart:math' as math;

import 'package:flutter/widgets.dart';

import '../common/drawing.dart';
import '../common/state_painter.dart';
import '../state_animation_id.dart';

/// `account_blocked` (030 R4) — o café fica triste e as grades descem na frente dele, com uma
/// batida no fim. Marcos: appears 0 · sad_face 300 · bars_start 500 · bars_down 1300 · slam 1400.
/// ViewBox 130 × 130.
class AccountBlockedPainter extends StatePainter {
  AccountBlockedPainter({required super.ms, required super.colors});

  static final t = StateAnimationId.accountBlocked.timeline;

  @override
  void paint(Canvas canvas, Size size) {
    StateDrawing.viewBox(canvas, size, 130, 130, () {
      final appear = StateDrawing.keyframes(ms, [(0, 0), (300, 1)]);
      final sad = StateDrawing.keyframes(ms, [(t.msOf('sad_face').toDouble() - 200, 0), (t.msOf('sad_face').toDouble(), 1)]);
      final drop = StateDrawing.keyframes(
          ms, [(t.msOf('bars_start').toDouble(), 0), (t.msOf('bars_down').toDouble(), 1)], Curves.easeIn);
      // Batida: um tremor curto que some no quadro final.
      final slam = StateDrawing.keyframes(ms, [(t.msOf('bars_down').toDouble(), 1), (t.msOf('slam').toDouble(), 0)]);
      final shake = math.sin(ms / 20) * 2 * slam;

      final cup = StateDrawing.cupBody(left: 38, right: 92, top: 56, wallBottom: 98, r: 12);
      canvas.drawPath(cup, StateDrawing.fill(colors.porcelain.withValues(alpha: appear)));
      canvas.drawPath(cup, StateDrawing.stroke(colors.porcelainLine.withValues(alpha: appear), 3));
      canvas.drawLine(const Offset(42, 62), const Offset(88, 62), StateDrawing.stroke(colors.coffee.withValues(alpha: appear), 4));
      final face = colors.coffeeDeep.withValues(alpha: appear);
      canvas.drawCircle(const Offset(56, 76), 2, StateDrawing.fill(face));
      canvas.drawCircle(const Offset(74, 76), 2, StateDrawing.fill(face));
      // Boca: reta (neutra) até ficar triste.
      canvas.drawPath(
          Path()
            ..moveTo(57, 90)
            ..quadraticBezierTo(65, 90 - 6 * sad, 73, 90),
          StateDrawing.stroke(face, 3, cap: StrokeCap.round));

      if (drop > 0) {
        final bars = StateDrawing.stroke(colors.textSecondary, 4, cap: StrokeCap.round);
        final bottom = 12 + 100 * drop;
        canvas.save();
        canvas.translate(shake, 0);
        for (final x in const [30.0, 48.0, 65.0, 82.0, 100.0]) {
          canvas.drawLine(Offset(x, 12), Offset(x, bottom), bars);
        }
        canvas.drawLine(const Offset(26, 14), const Offset(104, 14), bars);
        canvas.drawLine(Offset(26, bottom), Offset(104, bottom), bars);
        canvas.restore();
      }
    });
  }
}
