import 'package:flutter/widgets.dart';

import '../../foundations/app_scene_colors.dart';
import '../common/drawing.dart';
import '../common/state_painter.dart';
import '../state_animation_id.dart';

/// `coffee_pass` — o café passa pela tela de baixo para cima: a frente ondulada cobre a tela
/// atual (0–950, "covered") e a borda de trás, com gotas, revela o destino (950–1900).
/// Prévia: `passUp`/`slosh`/`drip`. Tela inteira.
class CoffeePassPainter extends StatePainter {
  CoffeePassPainter({required super.ms, required super.colors});

  static final t = StateAnimationId.coffeePass.timeline;

  /// Altura (y) da frente e da borda de trás no instante [ms] para a tela de altura [h].
  static ({double front, double back}) edges(double ms, double h) {
    final amp = h * 0.03;
    final f = t.phaseBetween(ms, 'pass_starts', 'covered', curve: Curves.easeIn);
    final b = t.phaseBetween(ms, 'covered', 'revealed', curve: Curves.easeOut);
    return (
      front: h + amp * 2 - (h + amp * 5) * f,
      back: h + amp * 5 - (h + amp * 8) * b,
    );
  }

  @override
  void paint(Canvas canvas, Size size) {
    final e = edges(ms, size.height);
    StateDrawing.liquidBand(
      canvas,
      size,
      frontY: e.front,
      backY: e.back,
      t: ms / 1000,
      color: colors.coffee,
      edge: colors.crema,
      gradient: LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [AppSceneColors.values.coffeeTop, colors.coffeeDeep],
      ),
      dripColor: colors.coffeeDeep,
    );
  }
}
