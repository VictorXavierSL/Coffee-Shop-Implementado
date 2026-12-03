import 'package:flutter/animation.dart';
import 'package:flutter/foundation.dart';

/// Um marco da linha do tempo: nome e instante em ms desde o início da animação.
@immutable
class TimelineMark {
  const TimelineMark(this.name, this.ms);

  final String name;
  final int ms;

  @override
  String toString() => '$name@$ms';
}

/// Linha do tempo única de uma animação (spec 003 A2; 012 FR-014).
///
/// A animação calcula os seus intervalos **a partir destes marcos** (nunca de números soltos);
/// na onda 8 o som lê os mesmos marcos. Mudar um tempo aqui muda os dois juntos.
@immutable
class AnimationTimeline {
  const AnimationTimeline({
    required this.durationMs,
    required this.marks,
    this.loops = false,
    this.isStatic = false,
  });

  final int durationMs;
  final List<TimelineMark> marks;

  /// Só o loading (`coffee_steaming`) fica em laço.
  final bool loops;

  /// Ilustração parada (ex.: `cup_empty`): mostra direto o quadro final.
  final bool isStatic;

  Duration get duration => Duration(milliseconds: durationMs);

  /// Instante (ms) do marco [name]. Marco inexistente é erro de programação.
  int msOf(String name) {
    for (final m in marks) {
      if (m.name == name) return m.ms;
    }
    throw ArgumentError.value(name, 'name', 'marco inexistente');
  }

  /// `Interval` (fração da duração) entre dois marcos.
  Interval intervalBetween(String from, String to, {Curve curve = Curves.linear}) =>
      intervalMs(msOf(from), msOf(to), curve: curve);

  /// `Interval` entre dois instantes em ms (use só com valores derivados dos marcos).
  Interval intervalMs(int fromMs, int toMs, {Curve curve = Curves.linear}) =>
      Interval(fromMs / durationMs, toMs / durationMs, curve: curve);

  /// Progresso 0–1 entre dois marcos, para o instante [ms].
  double phaseBetween(double ms, String from, String to, {Curve curve = Curves.linear}) =>
      phase(ms, msOf(from), msOf(to), curve: curve);

  /// Progresso 0–1 entre dois instantes, para o instante [ms].
  static double phase(double ms, int fromMs, int toMs, {Curve curve = Curves.linear}) {
    if (toMs <= fromMs) return ms >= toMs ? 1 : 0;
    final t = ((ms - fromMs) / (toMs - fromMs)).clamp(0.0, 1.0);
    return curve.transform(t);
  }
}
