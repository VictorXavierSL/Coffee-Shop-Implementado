import 'dart:math' as math;

import 'package:flutter/widgets.dart';

import '../../foundations/app_color_tokens.dart';
import '../common/drawing.dart';
import '../common/state_painter.dart';
import '../state_animation_id.dart';

/// `account_review` (030 R4) — café de rosto neutro; uma chave encosta na xícara, dá duas voltas e
/// fica dentro dela. Marcos: appears 0 · key_touches 400 · turn_1 1000 · turn_2 1600 · key_in 1800.
/// ViewBox 130 × 130.
class AccountReviewPainter extends StatePainter {
  AccountReviewPainter({required super.ms, required super.colors});

  static final t = StateAnimationId.accountReview.timeline;

  @override
  void paint(Canvas canvas, Size size) {
    StateDrawing.viewBox(canvas, size, 130, 130, () {
      final appear = StateDrawing.keyframes(ms, [(0, 0), (300, 1)]);
      // A chave chega da direita até encostar; depois gira duas voltas e entra um pouco.
      final slide = StateDrawing.keyframes(ms, [(0, 30), (t.msOf('key_touches').toDouble(), 0)], Curves.easeOut);
      final turns = StateDrawing.keyframes(
          ms, [(t.msOf('key_touches').toDouble(), 0), (t.msOf('turn_2').toDouble(), 2)], Curves.easeInOut);
      final sink = StateDrawing.keyframes(ms, [(t.msOf('turn_2').toDouble(), 0), (t.msOf('key_in').toDouble(), 6)]);
      ReviewCup.paint(canvas, colors, appear: appear);
      ReviewKey.paint(canvas, colors, dx: slide - sink, turns: turns, alpha: appear);
    });
  }
}

/// `account_review_retry` — "Tentar de novo" sem sucesso: a mesma cena, só mais uma volta da chave.
class AccountReviewRetryPainter extends StatePainter {
  AccountReviewRetryPainter({required super.ms, required super.colors});

  static final t = StateAnimationId.accountReviewRetry.timeline;

  @override
  void paint(Canvas canvas, Size size) {
    StateDrawing.viewBox(canvas, size, 130, 130, () {
      final turns = StateDrawing.keyframes(ms, [(0, 0), (t.durationMs.toDouble(), 1)], Curves.easeInOut);
      ReviewCup.paint(canvas, colors, appear: 1);
      ReviewKey.paint(canvas, colors, dx: -6, turns: turns, alpha: 1);
    });
  }
}

/// A xícara de rosto neutro (olhos e boca reta).
abstract final class ReviewCup {
  static void paint(Canvas canvas, AppColorTokens c, {required double appear}) {
    final cup = StateDrawing.cupBody(left: 28, right: 82, top: 56, wallBottom: 98, r: 12);
    canvas.drawPath(cup, StateDrawing.fill(c.porcelain.withValues(alpha: appear)));
    canvas.drawPath(cup, StateDrawing.stroke(c.porcelainLine.withValues(alpha: appear), 3));
    canvas.drawLine(const Offset(32, 62), const Offset(78, 62), StateDrawing.stroke(c.coffee.withValues(alpha: appear), 4));
    final eye = StateDrawing.fill(c.coffeeDeep.withValues(alpha: appear));
    canvas.drawCircle(const Offset(46, 76), 2, eye);
    canvas.drawCircle(const Offset(64, 76), 2, eye);
    canvas.drawLine(const Offset(47, 88), const Offset(63, 88),
        StateDrawing.stroke(c.coffeeDeep.withValues(alpha: appear), 3, cap: StrokeCap.round));
  }
}

/// A chave: cabeça redonda à direita e haste com dentes apontando para a xícara.
abstract final class ReviewKey {
  static const _center = Offset(100, 78);

  static void paint(Canvas canvas, AppColorTokens c, {required double dx, required double turns, required double alpha}) {
    final paint = StateDrawing.stroke(c.textSecondary.withValues(alpha: alpha), 3, cap: StrokeCap.round);
    canvas.save();
    canvas.translate(_center.dx + dx, _center.dy);
    // A volta da chave: gira no próprio eixo (vista de frente, achata e volta).
    final squash = math.cos(turns * 2 * math.pi).abs().clamp(0.15, 1.0);
    canvas.scale(1, squash);
    canvas.drawCircle(const Offset(14, 0), 8, paint);
    canvas.drawLine(const Offset(6, 0), const Offset(-16, 0), paint);
    canvas.drawLine(const Offset(-12, 0), const Offset(-12, 6), paint);
    canvas.drawLine(const Offset(-6, 0), const Offset(-6, 5), paint);
    canvas.restore();
  }
}
