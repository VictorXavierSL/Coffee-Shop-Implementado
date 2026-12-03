import 'package:flutter/widgets.dart';

import '../../foundations/app_scene_colors.dart';
import '../common/drawing.dart';
import '../common/state_painter.dart';
import '../state_animation_id.dart';

/// `coffee_steaming` — café fumegante (loading e Launch). Prévia 04: xícara cor de marca com o
/// café escuro e três fios de vapor (`steam`: sobem 42, alargam 1,4× e somem). Laço de 2800 ms,
/// com os fios defasados de 1/4 da volta.
class CoffeeSteamingPainter extends StatePainter {
  CoffeeSteamingPainter({required super.ms, required super.colors});

  static final _timeline = StateAnimationId.coffeeSteaming.timeline;

  @override
  void paint(Canvas canvas, Size size) {
    final loop = _timeline.msOf('loop_end').toDouble();
    final scene = AppSceneColors.values;
    StateDrawing.viewBox(canvas, size, 130, 150, () {
      for (var i = 0; i < 3; i++) {
        final local = (ms + loop - i * loop / 4) % loop;
        final y = StateDrawing.keyframes(local, [(0, 8), (loop, -34)], Curves.easeIn);
        final sx = StateDrawing.keyframes(local, [(0, 1), (loop, 1.4)], Curves.easeIn);
        final op = StateDrawing.keyframes(local, [(0, 0), (loop * 0.3, 0.8), (loop, 0)], Curves.easeIn);
        if (op <= 0) continue;
        final x = 45.0 + i * 20;
        StateDrawing.transformed(canvas, origin: Offset(x, 26), translate: Offset(0, y), scaleX: sx, draw: () {
          final path = Path()
            ..moveTo(x, 50)
            ..quadraticBezierTo(x - 8, 38, x, 26)
            ..quadraticBezierTo(x + 8, 14, x, 2);
          canvas.drawPath(path, StateDrawing.stroke(colors.crema.withValues(alpha: op), 4, cap: StrokeCap.round));
        });
      }
      canvas.drawPath(StateDrawing.cupBody(left: 25, right: 105, top: 62, wallBottom: 100, r: 34), StateDrawing.fill(colors.primary));
      canvas.drawPath(StateDrawing.cupHandle(x: 105, top: 72, reach: 8, height: 28), StateDrawing.stroke(colors.primary, 7));
      canvas.drawOval(Rect.fromCenter(center: const Offset(65, 62), width: 80, height: 16), StateDrawing.fill(scene.coffeeRim));
    });
  }
}
