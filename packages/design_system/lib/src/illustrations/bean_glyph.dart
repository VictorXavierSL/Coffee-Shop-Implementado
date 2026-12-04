import 'package:flutter/widgets.dart';

/// Quanto do grão está preenchido.
enum BeanFill { empty, half, full }

/// Grão de café da escala sensorial (prévia 04, 006 research R9): elipse 16×20 com a linha do
/// meio; cheio, meio (metade da esquerda) ou vazio.
class BeanGlyph extends StatelessWidget {
  const BeanGlyph({super.key, required this.fill, this.size = 16});

  /// Grão para o índice [value] (0–5, passo 0,5) na posição [index] (0–4).
  factory BeanGlyph.forIndex(double value, int index, {Key? key, double size = 16}) {
    final rest = value - index;
    final fill = rest >= 1
        ? BeanFill.full
        : rest >= .5
            ? BeanFill.half
            : BeanFill.empty;
    return BeanGlyph(key: key, fill: fill, size: size);
  }

  final BeanFill fill;

  /// Largura; a altura é 1,25 × a largura.
  final double size;

  static const empty = Color(0xFFE9DDD2);
  static const full = Color(0xFF5A3420);
  static const stroke = Color(0xFF8B5E3C);

  @override
  Widget build(BuildContext context) => CustomPaint(
        size: Size(size, size * 1.25),
        painter: _BeanPainter(fill),
      );
}

class _BeanPainter extends CustomPainter {
  _BeanPainter(this.fill);

  final BeanFill fill;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    final oval = rect.deflate(1);
    final paint = Paint()..style = PaintingStyle.fill;
    switch (fill) {
      case BeanFill.full:
        paint.color = BeanGlyph.full;
      case BeanFill.empty:
        paint.color = BeanGlyph.empty;
      case BeanFill.half:
        paint.shader = const LinearGradient(
          colors: [BeanGlyph.full, BeanGlyph.full, BeanGlyph.empty, BeanGlyph.empty],
          stops: [0, .5, .5, 1],
        ).createShader(rect);
    }
    canvas.drawOval(oval, paint);
    final line = Paint()
      ..color = BeanGlyph.stroke
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.2;
    canvas.drawOval(oval, line);
    // Linha do meio do grão, levemente curva.
    final w = size.width;
    final h = size.height;
    final path = Path()
      ..moveTo(w * .5, h * .12)
      ..cubicTo(w * .32, h * .38, w * .68, h * .62, w * .5, h * .88);
    canvas.drawPath(path, line);
  }

  @override
  bool shouldRepaint(_BeanPainter old) => old.fill != fill;
}
