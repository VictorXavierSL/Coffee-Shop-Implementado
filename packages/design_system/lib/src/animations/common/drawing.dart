import 'dart:math' as math;

import 'package:flutter/widgets.dart';

/// Peças de desenho das animações de estado (spec 003), copiadas da **prévia 04**
/// (`.claude/skills/visual-nao-implementado-04/index.html`), que é o padrão visual do projeto.
///
/// Cada cena usa o `viewBox` do SVG da prévia ([viewBox]) com as mesmas coordenadas, e os
/// movimentos seguem os `@keyframes` do CSS da prévia ([keyframes]).
abstract final class StateDrawing {
  /// Unidades da prévia que cabem no lado do quadrado da animação. Com 160, a xícara derramada
  /// (viewBox de 180) ocupa ~63 % da largura, como na moldura de celular da prévia.
  static const unitsPerSide = 160.0;

  /// Desenha [draw] no sistema de coordenadas do SVG da prévia (largura [w] × altura [h]),
  /// centrado e escalado para o quadrado de [size].
  static void viewBox(Canvas canvas, Size size, double w, double h, void Function() draw) {
    final scale = math.min(size.width, size.height) / unitsPerSide;
    canvas.save();
    canvas.translate((size.width - w * scale) / 2, (size.height - h * scale) / 2);
    canvas.scale(scale);
    draw();
    canvas.restore();
  }

  /// Valor de um `@keyframes` no instante [ms]. [frames] = pares (ms, valor) em ordem; antes do
  /// primeiro vale o primeiro e depois do último vale o último. A [curve] vale para cada trecho,
  /// como o `animation-timing-function` do CSS.
  static double keyframes(double ms, List<(double, double)> frames, [Curve curve = Curves.linear]) {
    if (ms <= frames.first.$1) return frames.first.$2;
    for (var i = 1; i < frames.length; i++) {
      final (t1, v1) = frames[i];
      if (ms <= t1) {
        final (t0, v0) = frames[i - 1];
        if (t1 == t0) return v1;
        return v0 + (v1 - v0) * curve.transform(((ms - t0) / (t1 - t0)).clamp(0.0, 1.0));
      }
    }
    return frames.last.$2;
  }

  /// Gira e desloca o desenho de [draw] como o `transform` do CSS, em torno de [origin].
  static void transformed(
    Canvas canvas, {
    required Offset origin,
    Offset translate = Offset.zero,
    double degrees = 0,
    double scaleX = 1,
    double scaleY = 1,
    required void Function() draw,
  }) {
    canvas.save();
    canvas.translate(origin.dx + translate.dx, origin.dy + translate.dy);
    if (degrees != 0) canvas.rotate(degrees * math.pi / 180);
    if (scaleX != 1 || scaleY != 1) canvas.scale(scaleX, scaleY);
    canvas.translate(-origin.dx, -origin.dy);
    draw();
    canvas.restore();
  }

  /// Corpo de xícara da prévia: topo de [left] a [right] em [top], parede reta até [wallBottom]
  /// e fundo arredondado com raio [r] (`h… v… a r r 0 0 1 … h… a r r 0 0 1 …z`).
  static Path cupBody({required double left, required double right, required double top, required double wallBottom, required double r}) {
    final bottom = wallBottom + r;
    return Path()
      ..moveTo(left, top)
      ..lineTo(right, top)
      ..lineTo(right, wallBottom)
      ..arcToPoint(Offset(right - r, bottom), radius: Radius.circular(r))
      ..lineTo(left + r, bottom)
      ..arcToPoint(Offset(left, wallBottom), radius: Radius.circular(r))
      ..close();
  }

  /// Alça em "D" da prévia: sai de ([x], [top]), avança [reach] e desce [height] com raio
  /// `height / 2` (`M x top h reach a … 0 height h -reach`).
  static Path cupHandle({required double x, required double top, required double reach, required double height}) => Path()
    ..moveTo(x, top)
    ..lineTo(x + reach, top)
    ..arcToPoint(Offset(x + reach, top + height), radius: Radius.circular(height / 2))
    ..lineTo(x, top + height);

  /// Contorno (traço) com as pontas arredondadas.
  static Paint stroke(Color color, double width, {StrokeCap cap = StrokeCap.butt}) => Paint()
    ..color = color
    ..style = PaintingStyle.stroke
    ..strokeWidth = width
    ..strokeCap = cap
    ..strokeJoin = StrokeJoin.round;

  static Paint fill(Color color) => Paint()..color = color;

  /// Desenha só a fração [t] do caminho (traço "sendo desenhado", como o `stroke-dashoffset`).
  static void partialStroke(Canvas canvas, Path path, double t, Paint paint) {
    if (t <= 0) return;
    for (final metric in path.computeMetrics()) {
      canvas.drawPath(metric.extractPath(0, metric.length * t.clamp(0.0, 1.0)), paint);
    }
  }

  /// Onda da frente do líquido da prévia (`M0 9 Q37.5 0 75 9 T150 9 …`), repetida na largura
  /// [w], com a crista em [y], amplitude [amp] e deslocada por [shift] (0–1, o `slosh`).
  static Path waveTop(double w, double y, double amp, double shift, {double period = 150}) {
    final path = Path();
    final start = -period * 2 - shift * period;
    path.moveTo(start, y);
    for (var x = start; x < w + period; x += period) {
      path
        ..quadraticBezierTo(x + period / 4, y - amp, x + period / 2, y)
        ..quadraticBezierTo(x + period * 3 / 4, y + amp, x + period, y);
    }
    return path;
  }

  /// Faixa de líquido entre a frente (em cima, [frontY]) e a borda de trás (embaixo, [backY]),
  /// as duas onduladas; gotas pendem da borda de trás. Usada pelo café passando e pela saída do
  /// resultado do pagamento (`passUp`/`slosh`/`drip` da prévia). Com [gradient], o líquido vai do
  /// café claro em cima ao escuro embaixo, como na prévia.
  static void liquidBand(
    Canvas canvas,
    Size size, {
    required double frontY,
    required double backY,
    required double t,
    required Color color,
    required Color edge,
    Gradient? gradient,
    Color? dripColor,
    bool drips = true,
  }) {
    if (backY <= frontY) return;
    final w = size.width;
    final amp = math.max(6.0, size.height * 0.012);
    final path = Path()..moveTo(0, backY);
    for (var x = 0.0; x <= w + 8; x += 8) {
      path.lineTo(x, frontY + math.sin(x / w * math.pi * 3 + t * math.pi * 6) * amp);
    }
    for (var x = w + 8; x >= 0; x -= 8) {
      path.lineTo(x, backY + math.sin(x / w * math.pi * 2.4 - t * math.pi * 5) * amp);
    }
    path.close();
    final paint = Paint()..color = color;
    if (gradient != null) {
      paint.shader = gradient.createShader(Rect.fromLTRB(0, frontY - amp, w, math.max(backY, frontY + 1) + amp));
    }
    canvas.drawPath(path, paint);
    // Brilho na frente.
    final crest = Path()..moveTo(0, frontY + amp);
    for (var x = 0.0; x <= w + 8; x += 8) {
      crest.lineTo(x, frontY + math.sin(x / w * math.pi * 3 + t * math.pi * 6) * amp + amp);
    }
    canvas.drawPath(crest, Paint()
      ..color = edge.withValues(alpha: 0.35)
      ..style = PaintingStyle.stroke
      ..strokeWidth = amp * 0.6);
    if (drips && backY < size.height) {
      // Gotas da prévia: em 22 %, 58 % e 81 % da largura, com 22, 34 e 16 de comprimento.
      const spots = [(0.22, 22.0), (0.58, 34.0), (0.81, 16.0)];
      final dp = Paint()..color = dripColor ?? color;
      for (final (fx, len) in spots) {
        final x = w * fx;
        final y = backY + math.sin(x / w * math.pi * 2.4 - t * math.pi * 5) * amp;
        final l = len * (0.75 + 0.25 * math.sin(t * math.pi * 4 + fx * 10));
        canvas.drawRRect(
          RRect.fromRectAndCorners(Rect.fromLTWH(x - 5, y - 2, 10, l + 2),
              bottomLeft: const Radius.circular(8), bottomRight: const Radius.circular(8)),
          dp,
        );
      }
    }
  }
}
