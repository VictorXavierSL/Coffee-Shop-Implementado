import 'package:flutter/widgets.dart';

import '../../foundations/app_scene_colors.dart';
import '../common/drawing.dart';
import '../common/state_painter.dart';

/// `payment_failure` — uma fumaça vermelha sobe (nuvens `puff`, 1,6 s) e cobre a tela (o véu entra
/// em 1150–1650). Tela inteira. O X branco (1750 e 1950) é desenhado pelo [SmokeXPainter], no
/// centro do conteúdo do resultado.
class PaymentFailurePainter extends StatePainter {
  PaymentFailurePainter({required super.ms, required super.colors});

  /// Nuvens da prévia: (left %, tamanho px numa tela de 280, atraso s).
  static const puffs = [(-10.0, 180.0, 0.0), (30.0, 220.0, .12), (60.0, 190.0, .05), (-30.0, 240.0, .25), (45.0, 260.0, .3), (10.0, 230.0, .18), (70.0, 200.0, .35)];

  @override
  void paint(Canvas canvas, Size size) {
    final s = AppSceneColors.values;
    canvas.drawRect(Offset.zero & size, StateDrawing.fill(s.smokeBase));
    final k = size.width / 280;
    for (final (left, px, delay) in puffs) {
      final local = ms - delay * 1000;
      if (local <= 0) continue;
      final y = StateDrawing.keyframes(local, [(0, 0), (1600, -0.95)], Curves.easeOut);
      final scale = StateDrawing.keyframes(local, [(0, .35), (1600, 2.3)], Curves.easeOut);
      final op = StateDrawing.keyframes(local, [(0, 0), (400, .95), (1600, .95)], Curves.easeOut);
      final d = px * k;
      // `bottom: -40%`: o centro começa abaixo da tela e sobe 95 % do próprio tamanho.
      final center = Offset(size.width * left / 100 + d / 2, size.height * 1.4 - d / 2 + d * y);
      final r = d / 2 * scale;
      canvas.drawCircle(center, r, Paint()
        ..shader = RadialGradient(
          colors: [s.smokePuffCenter.withValues(alpha: op), s.smokePuff.withValues(alpha: op), s.smokePuff.withValues(alpha: 0)],
          stops: const [0, .6, .72],
        ).createShader(Rect.fromCircle(center: center, radius: r))
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 6));
    }
    final cover = StateDrawing.keyframes(ms, [(1150, 0), (1650, 1)], Curves.ease);
    if (cover > 0) {
      final rect = Offset.zero & size;
      canvas.drawRect(rect, Paint()
        ..shader = RadialGradient(
          center: const Alignment(0, 0.2),
          radius: 0.9,
          colors: [s.smokeBright.withValues(alpha: cover), colors.smoke.withValues(alpha: cover)],
        ).createShader(rect));
    }
  }
}

/// O X branco da prévia (`.xmark`, viewBox 96): dois traços de 12, desenhados em 0,4 s cada.
class SmokeXPainter extends CustomPainter {
  SmokeXPainter({required this.first, required this.second, required this.color});

  final double first;
  final double second;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final k = size.shortestSide / 96;
    canvas.save();
    canvas.scale(k);
    final paint = StateDrawing.stroke(color, 12, cap: StrokeCap.round);
    StateDrawing.partialStroke(canvas, Path()..moveTo(22, 22)..lineTo(74, 74), first, paint);
    StateDrawing.partialStroke(canvas, Path()..moveTo(74, 22)..lineTo(22, 74), second, paint);
    canvas.restore();
  }

  @override
  bool shouldRepaint(SmokeXPainter old) => old.first != first || old.second != second || old.color != color;
}
