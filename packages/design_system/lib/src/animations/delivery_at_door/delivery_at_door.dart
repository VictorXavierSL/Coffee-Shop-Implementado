import 'dart:math' as math;

import 'package:flutter/widgets.dart';

import '../coffee_pass/coffee_pass.dart';
import '../state_animation_id.dart';

/// `delivery_at_door` (016 R7) — "Seu café está na porta!": o café passa pela tela (mesma onda do
/// `coffee_pass`) com uma motinha andando sobre a frente; buzina em 750 e 950 ms (sons da 012,
/// onda 8) e revela a tela em 1900 ms.
class DeliveryAtDoorPainter extends CoffeePassPainter {
  DeliveryAtDoorPainter({required super.ms, required super.colors});

  static final t = StateAnimationId.deliveryAtDoor.timeline;

  @override
  void paint(Canvas canvas, Size size) {
    super.paint(canvas, size);
    final e = CoffeePassPainter.edges(ms, size.height);
    final y = e.front.clamp(size.height * 0.15, size.height * 0.85);
    final p = (ms / t.durationMs).clamp(0.0, 1.0);
    final x = size.width * (-0.15 + 1.3 * p);
    // Pulinho nas buzinas.
    final hop = (_near(ms, t.msOf('horn_1')) + _near(ms, t.msOf('horn_2'))) * size.height * 0.02;
    _moto(canvas, Offset(x, y - size.height * 0.06 - hop), size.shortestSide * 0.12);
  }

  static double _near(double ms, int mark) => math.max(0, 1 - (ms - mark).abs() / 80);

  void _moto(Canvas canvas, Offset c, double s) {
    final body = Paint()..color = colors.primary;
    final wheel = Paint()
      ..color = colors.coffeeDeep
      ..style = PaintingStyle.stroke
      ..strokeWidth = s * 0.12;
    canvas.drawCircle(c + Offset(-s * 0.45, s * 0.35), s * 0.22, wheel);
    canvas.drawCircle(c + Offset(s * 0.45, s * 0.35), s * 0.22, wheel);
    final frame = Path()
      ..moveTo(c.dx - s * 0.5, c.dy + s * 0.2)
      ..lineTo(c.dx + s * 0.3, c.dy + s * 0.2)
      ..lineTo(c.dx + s * 0.5, c.dy - s * 0.2)
      ..lineTo(c.dx - s * 0.1, c.dy - s * 0.1)
      ..close();
    canvas.drawPath(frame, body);
    // Caixa do café na garupa.
    canvas.drawRect(Rect.fromCenter(center: c + Offset(-s * 0.4, -s * 0.15), width: s * 0.4, height: s * 0.35),
        Paint()..color = colors.crema);
    // Entregador.
    canvas.drawCircle(c + Offset(s * 0.05, -s * 0.45), s * 0.15, Paint()..color = colors.coffeeDeep);
  }
}
