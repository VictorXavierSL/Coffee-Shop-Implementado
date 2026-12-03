import 'package:flutter/widgets.dart';

import '../common/drawing.dart';
import '../common/state_painter.dart';
import '../server_down/server_down.dart';

/// `server_down_recover` — tentar de novo deu certo: a xícara volta ao letreiro (0–700), ele pisca
/// ao ligar (750/850/920) e acende (1000); o café passa a partir de 1300 (`CoffeePassTransition`).
/// Prévia 04: `cupBack` (0,7 s) e `signOn` (1,3 s), com o brilho da cor de marca.
class ServerDownRecoverPainter extends StatePainter {
  ServerDownRecoverPainter({required super.ms, required super.colors});

  static const signOn = <(double, double)>[
    (0, .25), (715, .25), (750, .9), (790, .2), (850, .9), (890, .2), (920, .9), (950, .2), (1000, 1), (1300, 1),
  ];

  @override
  void paint(Canvas canvas, Size size) {
    const curve = Cubic(0.2, 0.8, 0.3, 1);
    final back = StateDrawing.keyframes(ms, [(0, 0), (700, 1)], curve);
    StateDrawing.viewBox(canvas, size, 170, 170, () {
      SignScene.paint(
        canvas,
        colors,
        neon: StateDrawing.keyframes(ms, signOn),
        cupY: SignScene.fallenY * (1 - back),
        cupDegrees: SignScene.fallenDegrees * (1 - back),
        glow: 1,
      );
    });
  }
}
