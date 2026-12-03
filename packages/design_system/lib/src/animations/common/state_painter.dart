import 'package:flutter/widgets.dart';

import '../../foundations/app_color_tokens.dart';
import '../animation_timeline.dart';

/// Base das animações de estado: desenha o quadro do instante [ms] com as cores do tema.
abstract class StatePainter extends CustomPainter {
  StatePainter({required this.ms, required this.colors});

  /// Instante em ms desde o início da animação (o quadro final é `durationMs`).
  final double ms;
  final AppColorTokens colors;

  /// Atalho para [AnimationTimeline.phase].
  double phase(int fromMs, int toMs, [Curve curve = Curves.linear]) =>
      AnimationTimeline.phase(ms, fromMs, toMs, curve: curve);

  @override
  bool shouldRepaint(covariant StatePainter oldDelegate) =>
      oldDelegate.ms != ms || oldDelegate.colors != colors;
}
