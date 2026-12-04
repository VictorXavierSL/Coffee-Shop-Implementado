import 'package:flutter/material.dart';

import '../../sound/app_sounds.dart';
import '../../animations/animation_timeline.dart';
import '../../animations/common/drawing.dart';
import '../../animations/payment_failure/payment_failure.dart';
import '../../animations/payment_success/payment_success.dart';
import '../../animations/state_animation_id.dart';
import '../../animations/state_animation_view.dart';
import '../../foundations/app_spacing.dart';
import '../../foundations/app_theme.dart';
import '../../foundations/app_typography.dart';
import '../action_button/action_button_component.dart';
import '../action_button/action_button_factory.dart';
import 'payment_result_view_model.dart';

/// Resultado do pagamento em tela inteira, "como se o celular fosse a xícara" (spec 003 US3).
///
/// Entrada: o café (ou a fumaça) cobre a tela; só então aparecem símbolo, texto e botões.
/// Não avança sozinha. Ao tocar num botão, o líquido continua subindo e passa (800 ms) e só
/// depois chama `onExitTo(destino)`.
class PaymentResultComponent extends StatefulWidget {
  const PaymentResultComponent({super.key, required this.viewModel});

  final PaymentResultViewModel viewModel;

  @override
  State<PaymentResultComponent> createState() => _PaymentResultComponentState();
}

class _PaymentResultComponentState extends State<PaymentResultComponent> with TickerProviderStateMixin {
  bool _covered = false;
  String? _exitingTo;
  late final AnimationController _exit = AnimationController(vsync: this, duration: paymentExitTimeline.duration)
    ..addStatusListener((s) {
      if (s == AnimationStatus.completed && _exitingTo != null) widget.viewModel.onExitTo(_exitingTo!);
    });

  /// Símbolo (certo de leite ou X): começa quando a tela fica cheia (1500) e termina em 2300 ms.
  late final AnimationController _symbol = AnimationController(vsync: this, duration: const Duration(milliseconds: 800));

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.maybeDisableAnimationsOf(context) ?? false) {
      _covered = true;
      _symbol.value = 1;
    }
  }

  @override
  void dispose() {
    _exit.dispose();
    _symbol.dispose();
    super.dispose();
  }

  void _leave(String destination) {
    if (!_covered || _exitingTo != null) return;
    _exitingTo = destination;
    if (MediaQuery.maybeDisableAnimationsOf(context) ?? false) {
      widget.viewModel.onExitTo(destination);
      return;
    }
    setState(() {});
    AppSounds.instance.cue(widget.viewModel.outcome == PaymentOutcome.approved ? 'payment_exit_success' : 'payment_exit_failure');
    _exit.forward(from: 0);
  }

  void _onMark(String mark) {
    if (mark == 'screen_full' && !_covered) {
      setState(() => _covered = true);
      _symbol.forward(from: 0);
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final s = context.sceneColors;
    final vm = widget.viewModel;
    final approved = vm.outcome == PaymentOutcome.approved;
    final content = Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        SizedBox.square(
          dimension: approved ? 150 : 96,
          child: AnimatedBuilder(
            animation: _symbol,
            builder: (context, _) {
              // Tempo local desde a tela cheia: o símbolo começa em +250 ms (1750 na linha do tempo).
              final ms = _symbol.value * 800;
              return CustomPaint(
                painter: approved
                    ? LatteCheckPainter(
                        check: StateDrawing.keyframes(ms, [(250, 0), (1000, 1)], Curves.easeOut),
                        foam: StateDrawing.keyframes(ms, [(700, 0), (800, 1)]),
                        milk: c.milk,
                      )
                    : SmokeXPainter(
                        first: StateDrawing.keyframes(ms, [(250, 0), (650, 1)], Curves.easeOut),
                        second: StateDrawing.keyframes(ms, [(450, 0), (850, 1)], Curves.easeOut),
                        color: s.onStage,
                      ),
              );
            },
          ),
        ),
        const SizedBox(height: AppSpacing.md),
        Text(vm.title, textAlign: TextAlign.center, style: AppTypography.headline.copyWith(color: s.onStage)),
        const SizedBox(height: AppSpacing.sm),
        Text(vm.message,
            textAlign: TextAlign.center, style: AppTypography.body.copyWith(color: s.onStage.withValues(alpha: 0.85))),
        const SizedBox(height: AppSpacing.lg),
        ActionButtonComponent(
          viewModel: ActionButtonFactory.milk(
            label: vm.primary.label,
            onSmoke: !approved,
            onPressed: () => _leave(vm.primary.destination),
          ),
        ),
        const SizedBox(height: AppSpacing.xs),
        ActionButtonComponent(
          viewModel: ActionButtonFactory.glass(
            label: vm.secondary.label,
            onPressed: () => _leave(vm.secondary.destination),
          ),
        ),
      ],
    );

    return ColoredBox(
      color: c.background,
      child: Stack(
        fit: StackFit.expand,
        children: [
          // Entrada (o líquido/fumaça cobre a tela) — some na saída, quando a borda de trás passa.
          AnimatedBuilder(
            animation: _exit,
            builder: (context, child) {
              if (_exitingTo == null) return child!;
              return CustomPaint(
                size: Size.infinite,
                painter: _ExitPainter(
                  progress: _exit.value,
                  color: approved ? c.coffee : c.smoke,
                  edge: approved ? c.crema : c.milk,
                  gradient: approved ? [s.coffeeTop, c.coffeeDeep] : [s.smokeBright, c.smoke],
                ),
              );
            },
            child: StateAnimationView(id: vm.animation, onMark: _onMark),
          ),
          if (_exitingTo == null)
            SafeArea(
              child: Padding(
                padding: const EdgeInsets.all(AppSpacing.xl),
                child: AnimatedOpacity(
                  opacity: _covered ? 1 : 0,
                  duration: const Duration(milliseconds: 450),
                  child: IgnorePointer(ignoring: !_covered, child: content),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// Saída contínua (800 ms): o líquido/fumaça segue subindo e a borda de trás, ondulada e com
/// gotas, passa pela tela (prévia 04: `.pr.leaving` + `.tail`).
class _ExitPainter extends CustomPainter {
  _ExitPainter({required this.progress, required this.color, required this.edge, required this.gradient});

  final double progress;
  final Color color;
  final Color edge;
  final List<Color> gradient;

  @override
  void paint(Canvas canvas, Size size) {
    final amp = size.height * 0.03;
    final back = AnimationTimeline.phase(progress * paymentExitTimeline.durationMs, 0,
        paymentExitTimeline.msOf('destination'), curve: const Cubic(0.55, 0, 0.45, 1));
    StateDrawing.liquidBand(
      canvas,
      size,
      frontY: -amp * 4,
      backY: size.height + amp * 3 - (size.height + amp * 8) * back,
      t: progress,
      color: color,
      edge: edge,
      gradient: LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: gradient),
      dripColor: gradient.last,
      drips: gradient.first != gradient.last,
    );
  }

  @override
  bool shouldRepaint(_ExitPainter old) => old.progress != progress || old.color != color;
}
