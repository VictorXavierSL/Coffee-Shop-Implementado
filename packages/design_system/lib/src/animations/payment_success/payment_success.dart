import 'dart:math' as math;

import 'package:flutter/widgets.dart';

import '../../foundations/app_scene_colors.dart';
import '../common/drawing.dart';
import '../common/state_painter.dart';
import '../state_animation_id.dart';

/// `payment_success` — o café sobe e enche a tela (0–1500, `fillUp`), com a onda balançando na
/// frente (`slosh`). Tela inteira. O "certo" de leite sobre a crema (1750–2300) é desenhado pelo
/// [LatteCheckPainter], no centro do conteúdo do resultado.
class PaymentSuccessPainter extends StatePainter {
  PaymentSuccessPainter({required super.ms, required super.colors});

  static final t = StateAnimationId.paymentSuccess.timeline;

  @override
  void paint(Canvas canvas, Size size) {
    final s = AppSceneColors.values;
    canvas.drawRect(Offset.zero & size, StateDrawing.fill(s.latteBackground));
    final rise = StateDrawing.keyframes(ms, [(0, 0), (t.msOf('screen_full').toDouble(), 1)], const Cubic(0.35, 0, 0.25, 1));
    paintLiquid(canvas, size, top: size.height * (1 - rise), ms: ms, colors: (s.coffeeTop, colors.coffeeDeep));
  }

  /// Líquido da prévia: gradiente do café claro (em cima) ao escuro, com a onda de 18 px na frente.
  static void paintLiquid(Canvas canvas, Size size, {required double top, required double ms, required (Color, Color) colors}) {
    final (light, deep) = colors;
    const waveH = 18.0;
    final rect = Rect.fromLTRB(0, top, size.width, size.height + waveH);
    canvas.drawRect(rect, Paint()
      ..shader = LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [light, deep])
          .createShader(Rect.fromLTRB(0, top, size.width, math.max(top + 1, top + size.height))));
    // Onda: período de 1/4 da largura (a prévia repete 8 vezes em 200 %), 1,4 s por volta.
    final period = size.width / 4;
    final wave = StateDrawing.waveTop(size.width, top - waveH / 2, waveH / 2, (ms % 1400) / 1400 * 4, period: period)
      ..lineTo(size.width + period * 2, top + 1)
      ..lineTo(-period * 3, top + 1)
      ..close();
    canvas.drawPath(wave, StateDrawing.fill(light));
  }
}

/// O "certo" desenhado com leite sobre a crema (prévia: `.latte`, viewBox 150): círculo de crema,
/// traço de leite ([check] 0–1, `draw` de 0,75 s) e as bolhas de espuma ([foam] 0–1).
class LatteCheckPainter extends CustomPainter {
  LatteCheckPainter({required this.check, required this.foam, required this.milk});

  final double check;
  final double foam;
  final Color milk;

  @override
  void paint(Canvas canvas, Size size) {
    final s = AppSceneColors.values;
    final k = size.shortestSide / 150;
    canvas.save();
    canvas.scale(k);
    canvas.drawCircle(const Offset(75, 75), 68, Paint()
      ..shader = RadialGradient(colors: [s.cremaLight, s.cremaMid, s.cremaEdge], stops: const [0, .7, 1])
          .createShader(Rect.fromCircle(center: const Offset(75, 75), radius: 68)));
    final path = Path()
      ..moveTo(42, 78)
      ..lineTo(66, 102)
      ..lineTo(110, 52);
    final glow = StateDrawing.stroke(milk.withValues(alpha: 0.6), 17, cap: StrokeCap.round)
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 3);
    StateDrawing.partialStroke(canvas, path, check, glow);
    StateDrawing.partialStroke(canvas, path, check, StateDrawing.stroke(milk, 13, cap: StrokeCap.round));
    if (foam > 0) {
      final f = StateDrawing.fill(milk.withValues(alpha: foam.clamp(0.0, 1.0)));
      canvas.drawCircle(const Offset(112, 49), 4, f);
      canvas.drawCircle(const Offset(38, 75), 3, f);
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(LatteCheckPainter old) => old.check != check || old.foam != foam || old.milk != milk;
}
