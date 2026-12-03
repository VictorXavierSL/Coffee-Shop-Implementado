import 'dart:math' as math;

import 'package:flutter/widgets.dart';

import '../foundations/app_scene_colors.dart';
import '../foundations/app_theme.dart';

/// Café visto de cima, como as "fotos" em CSS da prévia 04: anéis de crema e café com bordas
/// nítidas, centrados em 50 % × 45 %. É o que aparece enquanto o produto não tem foto.
///
/// [variant] escolhe um dos quatro cafés da prévia; [CoffeeArt.forKey] escolhe pelo texto
/// (sempre o mesmo café para o mesmo produto).
class CoffeeArt extends StatelessWidget {
  const CoffeeArt({super.key, this.variant = 0, this.rings});

  /// Mesmo café para a mesma chave (id ou nome do produto).
  factory CoffeeArt.forKey(String? key) {
    final code = (key ?? '').codeUnits.fold<int>(0, (a, b) => (a * 31 + b) & 0x7fffffff);
    return CoffeeArt(variant: code % AppSceneColors.values.coffeeArt.length);
  }

  final int variant;

  /// Anéis próprios (ex.: a xícara do banner), no lugar das variantes.
  final List<(Color?, double)>? rings;

  @override
  Widget build(BuildContext context) => CustomPaint(
        painter: _CoffeeArtPainter(
          rings: rings ?? context.sceneColors.coffeeArt[variant % context.sceneColors.coffeeArt.length],
          container: context.colors.primaryContainer,
          center: rings == null ? const Offset(.5, .45) : const Offset(.5, .5),
          farthestCorner: rings == null,
        ),
        child: const SizedBox.expand(),
      );
}

class _CoffeeArtPainter extends CustomPainter {
  _CoffeeArtPainter({required this.rings, required this.container, required this.center, required this.farthestCorner});

  final List<(Color?, double)> rings;
  final Color container;
  final Offset center;
  final bool farthestCorner;

  @override
  void paint(Canvas canvas, Size size) {
    final c = Offset(size.width * center.dx, size.height * center.dy);
    // `radial-gradient(circle …)`: o raio vai até o canto mais distante (ou, na xícara, até a borda).
    final radius = farthestCorner
        ? math.sqrt(math.pow(math.max(c.dx, size.width - c.dx), 2) + math.pow(math.max(c.dy, size.height - c.dy), 2))
        : size.shortestSide / 2;
    for (final (color, stop) in rings.reversed) {
      canvas.drawCircle(c, radius * stop, Paint()..color = color ?? container);
    }
  }

  @override
  bool shouldRepaint(_CoffeeArtPainter old) => old.rings != rings || old.container != container;
}
