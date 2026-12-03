import 'package:flutter/widgets.dart';

import '../../foundations/app_color_tokens.dart';
import '../../foundations/app_typography.dart';
import '../common/drawing.dart';
import '../common/state_painter.dart';

/// `cup_empty` — não encontrado / indisponível: copo vazio com um "?" (ilustração parada).
/// Prévia 04: copo cônico com borda grossa, no viewBox 130 × 130.
class CupEmptyPainter extends StatePainter {
  CupEmptyPainter({required super.ms, required super.colors});

  @override
  void paint(Canvas canvas, Size size) {
    StateDrawing.viewBox(canvas, size, 130, 130, () => EmptyCup.paint(canvas, colors, fill: 0, question: 1));
  }
}

/// O copo da prévia, com o café enchendo de baixo para cima ([fill] 0–1) e o "?" ([question]
/// é a opacidade).
abstract final class EmptyCup {
  static Path outline() => Path()
    ..moveTo(30, 30)
    ..lineTo(100, 30)
    ..lineTo(92, 114)
    ..arcToPoint(const Offset(84, 121), radius: const Radius.circular(8))
    ..lineTo(46, 121)
    ..arcToPoint(const Offset(38, 114), radius: const Radius.circular(8))
    ..close();

  static void paint(Canvas canvas, AppColorTokens c, {required double fill, required double question}) {
    final cup = outline();
    if (fill > 0) {
      canvas.save();
      canvas.clipPath(cup);
      // `cupFill`: o retângulo (x 26, y 34, 78 × 90) cresce a partir da base.
      const bottom = 124.0;
      canvas.drawRect(Rect.fromLTRB(26, bottom - 90 * fill, 104, bottom), StateDrawing.fill(c.coffee));
      canvas.restore();
    }
    canvas.drawPath(cup, StateDrawing.stroke(c.textSecondary, 4));
    canvas.drawLine(const Offset(26, 30), const Offset(104, 30), StateDrawing.stroke(c.textSecondary, 6, cap: StrokeCap.round));
    final smile = Path()
      ..moveTo(44, 104)
      ..quadraticBezierTo(65, 110, 86, 104);
    canvas.drawPath(smile, StateDrawing.stroke(c.border, 4));
    if (question > 0) {
      final text = TextPainter(
        text: TextSpan(text: '?', style: AppTypography.body.copyWith(fontSize: 26, height: 1, color: c.textSecondary.withValues(alpha: question))),
        textDirection: TextDirection.ltr,
      )..layout();
      // Linha de base em y = 78, centrado em x = 65 (`text-anchor: middle`).
      final baseline = text.computeDistanceToActualBaseline(TextBaseline.alphabetic);
      text.paint(canvas, Offset(65 - text.width / 2, 78 - baseline));
    }
  }
}
