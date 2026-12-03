import 'package:flutter/widgets.dart';

import '../../foundations/app_color_tokens.dart';
import '../../foundations/app_scene_colors.dart';
import '../common/drawing.dart';
import '../common/state_painter.dart';

/// `no_internet` — sem internet: o vapor da xícara desenha o Wi-Fi e os arcos somem um a um
/// (o de fora termina em 1000, o do meio em 1600 e o de dentro em 2200) e ficam apagados.
/// Prévia 04: `arcOut` (0,6 s cada, de 1 para 0,08).
class NoInternetPainter extends StatePainter {
  NoInternetPainter({required super.ms, required super.colors});

  @override
  void paint(Canvas canvas, Size size) {
    double out(double start) => StateDrawing.keyframes(ms, [(start, 1), (start + 600, 0.08)], Curves.ease);
    StateDrawing.viewBox(canvas, size, 150, 160, () {
      WifiCup.paint(canvas, colors, arcs: [(out(400), 1), (out(1000), 1), (out(1600), 1)]);
    });
  }
}

/// Xícara com o Wi-Fi de vapor da prévia (viewBox 150 × 160). [arcs] = (opacidade, fração
/// desenhada) de **fora para dentro**.
abstract final class WifiCup {
  static final _arcs = [
    (const Offset(22, 58), const Offset(128, 58), 75.0),
    (const Offset(42, 78), const Offset(108, 78), 46.0),
    (const Offset(61, 97), const Offset(89, 97), 19.0),
  ];

  static void paint(Canvas canvas, AppColorTokens c, {required List<(double, double)> arcs}) {
    for (var i = 0; i < 3; i++) {
      final (from, to, r) = _arcs[i];
      final (op, drawn) = arcs[i];
      if (op <= 0) continue;
      final path = Path()
        ..moveTo(from.dx, from.dy)
        ..arcToPoint(to, radius: Radius.circular(r));
      StateDrawing.partialStroke(canvas, path, drawn, StateDrawing.stroke(c.crema.withValues(alpha: op.clamp(0.0, 1.0)), 7, cap: StrokeCap.round));
    }
    canvas.drawPath(StateDrawing.cupBody(left: 35, right: 115, top: 110, wallBottom: 122, r: 28), StateDrawing.fill(c.primary));
    canvas.drawPath(StateDrawing.cupHandle(x: 115, top: 116, reach: 6, height: 20), StateDrawing.stroke(c.primary, 6));
    canvas.drawOval(Rect.fromCenter(center: const Offset(75, 110), width: 80, height: 12), StateDrawing.fill(AppSceneColors.values.coffeeRim));
  }
}
