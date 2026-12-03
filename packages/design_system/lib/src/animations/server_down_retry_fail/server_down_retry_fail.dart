import 'package:flutter/widgets.dart';

import '../common/drawing.dart';
import '../common/state_painter.dart';
import '../server_down/server_down.dart';

/// `server_down_retry_fail` — tentar de novo falhou: o letreiro tenta ligar (300 e 400), dá choque
/// (600, 700, 760) e apaga (900); a xícara fica no chão. Prévia 04: `signFail` (1,4 s).
class ServerDownRetryFailPainter extends StatePainter {
  ServerDownRetryFailPainter({required super.ms, required super.colors});

  static const signFail = <(double, double)>[
    (0, .25), (300, .6), (340, .2), (400, .8), (440, .2), (600, 1), (640, .15), (700, 1), (740, .15),
    (760, 1), (800, .15), (900, .25), (1400, .25),
  ];

  @override
  void paint(Canvas canvas, Size size) {
    StateDrawing.viewBox(canvas, size, 170, 170, () {
      SignScene.paint(
        canvas,
        colors,
        neon: StateDrawing.keyframes(ms, signFail),
        cupY: SignScene.fallenY,
        cupDegrees: SignScene.fallenDegrees,
      );
    });
  }
}
