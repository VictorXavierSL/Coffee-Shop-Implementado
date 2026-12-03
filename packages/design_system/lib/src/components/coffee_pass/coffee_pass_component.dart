import 'package:flutter/widgets.dart';

import '../../animations/coffee_pass/coffee_pass.dart';
import '../../foundations/app_theme.dart';
import 'coffee_pass_view_model.dart';

/// Café passando pela tela inteira (spec 003 T009): cobre a tela atual de baixo para cima e,
/// quando a tela está coberta, chama `onCovered` (a cena troca o conteúdo por baixo); a borda de
/// trás, com gotas, revela o destino. Não é a transição geral do app (essa é da 013).
abstract final class CoffeePassTransition {
  /// Toca a passagem sobre tudo (no `Overlay`). Sem `Overlay` ou com "reduzir movimento", vira
  /// troca direta: `onCovered` e `onDone` são chamados na hora.
  static void play(BuildContext context, CoffeePassViewModel viewModel) {
    final overlay = Overlay.maybeOf(context, rootOverlay: true);
    final reduce = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    if (overlay == null || reduce) {
      viewModel.onCovered?.call();
      viewModel.onDone?.call();
      return;
    }
    late final OverlayEntry entry;
    entry = OverlayEntry(
      builder: (_) => _CoffeePassOverlay(
        viewModel: viewModel,
        onFinished: () {
          entry.remove();
          viewModel.onDone?.call();
        },
      ),
    );
    overlay.insert(entry);
  }
}

class _CoffeePassOverlay extends StatefulWidget {
  const _CoffeePassOverlay({required this.viewModel, required this.onFinished});

  final CoffeePassViewModel viewModel;
  final VoidCallback onFinished;

  @override
  State<_CoffeePassOverlay> createState() => _CoffeePassOverlayState();
}

class _CoffeePassOverlayState extends State<_CoffeePassOverlay> with SingleTickerProviderStateMixin {
  late final int _durationMs = widget.viewModel.timeline.durationMs;
  late final int _coveredMs = widget.viewModel.timeline.msOf(widget.viewModel.coveredMark);
  late final AnimationController _controller =
      AnimationController(vsync: this, duration: widget.viewModel.timeline.duration);
  bool _covered = false;

  @override
  void initState() {
    super.initState();
    _controller
      ..addListener(() {
        if (!_covered && _controller.value * _durationMs >= _coveredMs) {
          _covered = true;
          widget.viewModel.onCovered?.call();
        }
      })
      ..addStatusListener((s) {
        if (s == AnimationStatus.completed) widget.onFinished();
      })
      ..forward();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  /// Converte o tempo da saída (800 ms) para o da passagem completa (1900 ms), mantendo a
  /// coberta no mesmo ponto relativo.
  double _passMs(double ms) {
    const passCovered = 950.0;
    const passTotal = 1900.0;
    if (ms <= _coveredMs) return _coveredMs == 0 ? passCovered : ms / _coveredMs * passCovered;
    return passCovered + (ms - _coveredMs) / (_durationMs - _coveredMs) * (passTotal - passCovered);
  }

  @override
  Widget build(BuildContext context) {
    // Durante a passagem nada é tocável por baixo.
    return AbsorbPointer(
      child: AnimatedBuilder(
        animation: _controller,
        builder: (context, _) => CustomPaint(
          size: Size.infinite,
          painter: CoffeePassPainter(ms: _passMs(_controller.value * _durationMs), colors: context.colors),
        ),
      ),
    );
  }
}
