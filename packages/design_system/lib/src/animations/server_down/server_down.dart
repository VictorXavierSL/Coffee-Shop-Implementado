import 'package:flutter/widgets.dart';

import '../../foundations/app_color_tokens.dart';
import '../../foundations/app_typography.dart';
import '../../foundations/app_scene_colors.dart';
import '../common/drawing.dart';
import '../common/state_painter.dart';
import '../state_animation_id.dart';

/// `server_down` — fora do ar: a xícara desligada cai e bate (1000); depois o letreiro "CAFÉ" dá
/// choque (piscadas em 1350–1970) e apaga (2010). Prévia 04: `fall` (1,3 s) e `zap` (2,4 s).
class ServerDownPainter extends StatePainter {
  ServerDownPainter({required super.ms, required super.colors});

  static final t = StateAnimationId.serverDown.timeline;

  /// `zap` da prévia (opacidade do letreiro), em ms.
  static const zap = <(double, double)>[
    (0, .9), (1320, .9), (1350, 1), (1390, .15), (1460, 1), (1500, .15), (1540, .95), (1580, .15),
    (1710, .9), (1750, .15), (1780, .8), (1820, .15), (1970, .6), (2010, .2), (2400, .25),
  ];

  @override
  void paint(Canvas canvas, Size size) {
    const curve = Cubic(0.5, 0, 0.8, 1);
    final y = StateDrawing.keyframes(ms, [(0, -30), (1001, 46), (1144, 40), (1300, 46)], curve);
    final rot = StateDrawing.keyframes(ms, [(0, 0), (1001, 28), (1144, 24), (1300, 28)], curve);
    StateDrawing.viewBox(canvas, size, 170, 170, () {
      SignScene.paint(canvas, colors, neon: StateDrawing.keyframes(ms, zap), cupY: y, cupDegrees: rot);
    });
  }
}

/// Cena do letreiro "CAFÉ" da prévia (viewBox 170 × 170), usada no fora do ar e nas recuperações.
abstract final class SignScene {
  /// Xícara caída (`translateY(46px) rotate(28deg)`).
  static const fallenY = 46.0;
  static const fallenDegrees = 28.0;

  static void paint(
    Canvas canvas,
    AppColorTokens c, {
    required double neon,
    required double cupY,
    required double cupDegrees,
    double glow = 0,
  }) {
    final s = AppSceneColors.values;
    final pole = StateDrawing.stroke(s.signPole, 2);
    canvas.drawLine(const Offset(40, 0), const Offset(40, 22), pole);
    canvas.drawLine(const Offset(130, 0), const Offset(130, 22), pole);
    final board = RRect.fromRectAndRadius(const Rect.fromLTWH(20, 22, 130, 40), const Radius.circular(8));
    canvas.drawRRect(board, StateDrawing.fill(s.signBoard));
    canvas.drawRRect(board, StateDrawing.stroke(s.signBorder, 3));
    final text = TextPainter(
      text: TextSpan(
        text: 'CAFÉ',
        style: AppTypography.title.copyWith(
          fontSize: 17,
          height: 1,
          fontWeight: FontWeight.w700,
          color: c.primary.withValues(alpha: neon.clamp(0.0, 1.0)),
          shadows: glow > 0 ? [Shadow(color: c.primary.withValues(alpha: glow), blurRadius: 4)] : null,
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    final baseline = text.computeDistanceToActualBaseline(TextBaseline.alphabetic);
    text.paint(canvas, Offset(85 - text.width / 2, 49 - baseline));

    // Xícara desligada (caixa x 62–119, y 54–108; gira em torno do centro).
    StateDrawing.transformed(canvas, origin: const Offset(90.5, 81), translate: Offset(0, cupY), degrees: cupDegrees, draw: () {
      final line = StateDrawing.stroke(s.cupOff, 4);
      canvas.drawPath(StateDrawing.cupBody(left: 62, right: 106, top: 70, wallBottom: 90, r: 18), line);
      canvas.drawPath(StateDrawing.cupHandle(x: 106, top: 76, reach: 5, height: 16), line);
      final steam = StateDrawing.stroke(s.signBorder, 3);
      for (final x in const [76.0, 90.0]) {
        canvas.drawPath(Path()..moveTo(x, 64)..quadraticBezierTo(x - 4, 58, x, 54), steam);
      }
    });
    canvas.drawLine(const Offset(20, 160), const Offset(150, 160), StateDrawing.stroke(s.signBorder, 3));
  }
}
