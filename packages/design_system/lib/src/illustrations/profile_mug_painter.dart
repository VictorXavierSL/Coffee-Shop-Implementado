import 'dart:math' as math;

import 'package:flutter/widgets.dart';

/// `profile_mug` (010, FR-012): caneca de café vista de cima — sombra, alça, borda de cerâmica e
/// o anel de crema em volta da superfície do café. A foto (ou as iniciais) é desenhada por cima,
/// no círculo [surfaceRect]. Trocar a arte = trocar este painter (ver `docs/ASSETS.md`).
class ProfileMugPainter extends CustomPainter {
  const ProfileMugPainter({
    required this.ceramic,
    required this.ceramicLine,
    required this.crema,
    required this.coffee,
    required this.shadow,
  });

  final Color ceramic;
  final Color ceramicLine;
  final Color crema;
  final Color coffee;
  final Color shadow;

  /// Centro e raio da caneca dentro de [size] (a alça fica à direita).
  static ({Offset center, double radius}) mug(Size size) {
    final radius = size.height * 0.46;
    return (center: Offset(size.width * 0.44, size.height / 2), radius: radius);
  }

  /// Círculo da superfície do café, onde fica a foto.
  static Rect surfaceRect(Size size) {
    final m = mug(size);
    return Rect.fromCircle(center: m.center, radius: m.radius * 0.74);
  }

  @override
  void paint(Canvas canvas, Size size) {
    final m = mug(size);
    final c = m.center;
    final r = m.radius;
    // Sombra macia no pires.
    canvas.drawCircle(c.translate(r * 0.04, r * 0.08), r * 1.02,
        Paint()..color = shadow..maskFilter = const MaskFilter.blur(BlurStyle.normal, 8));
    // Alça (anel aberto à direita).
    final handle = Paint()
      ..color = ceramic
      ..style = PaintingStyle.stroke
      ..strokeWidth = r * 0.2
      ..strokeCap = StrokeCap.round;
    final handleRect = Rect.fromCircle(center: c.translate(r * 1.02, 0), radius: r * 0.34);
    canvas.drawArc(handleRect, -math.pi / 2.4, math.pi / 1.2, false, handle);
    canvas.drawArc(handleRect, -math.pi / 2.4, math.pi / 1.2, false,
        Paint()..color = ceramicLine..style = PaintingStyle.stroke..strokeWidth = 1);
    // Borda da caneca.
    canvas.drawCircle(c, r, Paint()..color = ceramic);
    canvas.drawCircle(c, r, Paint()..color = ceramicLine..style = PaintingStyle.stroke..strokeWidth = 1.2);
    // Café e anel de crema em volta da foto.
    canvas.drawCircle(c, r * 0.84, Paint()..color = coffee);
    canvas.drawCircle(c, r * 0.78, Paint()..color = crema..style = PaintingStyle.stroke..strokeWidth = r * 0.06);
  }

  @override
  bool shouldRepaint(ProfileMugPainter old) =>
      old.ceramic != ceramic || old.ceramicLine != ceramicLine || old.crema != crema || old.coffee != coffee;
}
