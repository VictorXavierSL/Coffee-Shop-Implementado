import 'package:flutter/widgets.dart';

import '../common/drawing.dart';
import '../common/state_painter.dart';
import '../no_internet/no_internet.dart';

/// `no_internet_return` — a rede voltou: os arcos são redesenhados de dentro para fora (0, 200 e
/// 400, 0,5 s cada), o Wi-Fi fica completo (900) e o café passa a partir de 1250
/// (`CoffeePassTransition`). Prévia 04: `arcIn`.
class NoInternetReturnPainter extends StatePainter {
  NoInternetReturnPainter({required super.ms, required super.colors});

  @override
  void paint(Canvas canvas, Size size) {
    (double, double) arc(double start) {
      final p = StateDrawing.keyframes(ms, [(start, 0), (start + 500, 1)], Curves.ease);
      // Antes de começar, o arco segue apagado (0,08), como no fim do `arcOut`.
      if (ms < start) return (0.08, 1);
      return (0.1 + 0.9 * p, p);
    }

    StateDrawing.viewBox(canvas, size, 150, 160, () {
      WifiCup.paint(canvas, colors, arcs: [arc(400), arc(200), arc(0)]);
    });
  }
}
