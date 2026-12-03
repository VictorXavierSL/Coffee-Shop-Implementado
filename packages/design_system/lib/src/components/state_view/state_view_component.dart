import 'package:flutter/material.dart';

import '../../animations/state_animation_id.dart';
import '../../animations/state_animation_view.dart';
import '../../foundations/app_spacing.dart';
import '../../foundations/app_theme.dart';
import '../../foundations/app_typography.dart';
import '../action_button/action_button_component.dart';
import '../action_button/action_button_factory.dart';
import '../action_button/action_button_view_model.dart';
import '../coffee_pass/coffee_pass_component.dart';
import '../coffee_pass/coffee_pass_factory.dart';
import 'state_view_view_model.dart';

/// Tela de estado com a animação do tipo (spec 003 T013/T014/T018).
///
/// - Toca a animação uma vez e para no quadro final (o loading fica em laço).
/// - Com `onRetry`, o toque na ação principal toca a recuperação: deu certo → café passando e
///   `onRecovered` quando a tela está coberta; falhou → animação de falha, na mesma tela.
///   Toques durante a animação são ignorados.
/// - `noInternet` com `networkRestored` → os arcos voltam, o café passa e `onRecovered`.
class StateViewComponent extends StatefulWidget {
  const StateViewComponent({super.key, required this.viewModel, this.playToken = 0});

  final StateViewViewModel viewModel;

  /// Mudar reinicia a animação (Sample App: "Repetir").
  final int playToken;

  /// Lado da animação na tela cheia e no loading compacto.
  static const animationSize = 220.0;
  static const compactSize = 72.0;

  @override
  State<StateViewComponent> createState() => _StateViewComponentState();
}

class _StateViewComponentState extends State<StateViewComponent> {
  late StateAnimationId _playing = widget.viewModel.animation;
  int _token = 0;
  bool _busy = false;
  bool _passStarted = false;

  StateViewViewModel get vm => widget.viewModel;

  @override
  void initState() {
    super.initState();
    if (vm.kind == StateViewKind.noInternet && vm.networkRestored) _playReturn();
  }

  @override
  void didUpdateWidget(StateViewComponent old) {
    super.didUpdateWidget(old);
    final kindChanged = old.viewModel.kind != vm.kind || old.viewModel.animation != vm.animation;
    if (kindChanged || old.playToken != widget.playToken) {
      _busy = false;
      _passStarted = false;
      _playing = vm.animation;
      _token++;
    }
    if (vm.kind == StateViewKind.noInternet && vm.networkRestored && !old.viewModel.networkRestored) {
      _playReturn();
    }
  }

  void _playReturn() {
    _busy = true;
    _passStarted = false;
    _playing = StateAnimationId.noInternetReturn;
    _token++;
  }

  Future<void> _retry() async {
    final onRetry = vm.onRetry;
    if (_busy || onRetry == null) return;
    setState(() => _busy = true);
    final startKind = vm.kind;
    final startAnimation = vm.animation;
    final recovery = StateViewViewModel.recoveryFor(startAnimation);
    final ok = await onRetry();
    if (!mounted) return;
    if (vm.kind != startKind || vm.animation != startAnimation) {
      // O erro mudou durante a tentativa (ex.: a internet caiu): a nova tela já começou do zero.
      setState(() => _busy = false);
      return;
    }
    if (recovery == null) {
      setState(() => _busy = false);
      if (ok) vm.onRecovered?.call();
      return;
    }
    final (success, failure) = recovery;
    setState(() {
      _passStarted = false;
      if (ok) {
        _playing = success;
      } else if (failure != null) {
        _playing = failure;
      } else {
        _busy = false;
      }
      _token++;
    });
  }

  void _onMark(String mark) {
    if (mark != 'pass_starts' || _passStarted) return;
    _passStarted = true;
    CoffeePassTransition.play(
      context,
      CoffeePassFactory.recovery(onCovered: () => vm.onRecovered?.call()),
    );
  }

  void _onCompleted() {
    final isFailure = _playing == StateAnimationId.serverDownRetryFail ||
        _playing == StateAnimationId.coffeeSpilledRetryFail;
    if (isFailure && mounted) setState(() => _busy = false);
  }

  ActionButtonViewModel? get _primary {
    final action = vm.action;
    if (vm.onRetry == null) return action;
    final base = action ?? ActionButtonFactory.primary(label: 'Tentar novamente', expand: false);
    return base.copyWith(onPressed: _retry, isLoading: false, isEnabled: !_busy);
  }

  /// Fundo e cores de texto de cada cena (prévia 04): loading em tela inteira e sem internet no
  /// palco escuro em gradiente; fora do ar no fundo liso escuro; os demais no fundo do tema.
  ({Decoration? background, Color title, Color message}) _scene(BuildContext context) {
    final c = context.colors;
    final s = context.sceneColors;
    return switch (vm.kind) {
      StateViewKind.loading || StateViewKind.noInternet => (
          background: BoxDecoration(gradient: s.stageGradient),
          title: s.onStage,
          message: s.onStageMuted,
        ),
      StateViewKind.serverDown => (
          background: BoxDecoration(color: s.stageSolid),
          title: s.onStageTitle,
          message: s.onStageBody,
        ),
      _ => (background: null, title: c.textPrimary, message: c.textSecondary),
    };
  }

  Widget _onScene(Decoration? background, Widget child) {
    final content = SafeArea(child: child);
    if (background == null) return content;
    return DecoratedBox(decoration: background, child: SizedBox.expand(child: content));
  }

  @override
  Widget build(BuildContext context) {
    if (vm.kind == StateViewKind.loading && vm.compact) {
      return Center(
        child: StateAnimationView(id: _playing, dimension: StateViewComponent.compactSize, playToken: _token),
      );
    }
    final scene = _scene(context);
    if (vm.kind == StateViewKind.loading) {
      return _onScene(
        scene.background,
        Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              StateAnimationView(id: _playing, dimension: StateViewComponent.animationSize, playToken: _token),
              if (vm.title != null) ...[
                const SizedBox(height: AppSpacing.sm),
                Text(vm.title!, textAlign: TextAlign.center, style: AppTypography.headline.copyWith(color: scene.title)),
              ],
              if (vm.message != null) ...[
                const SizedBox(height: AppSpacing.xs),
                Text(vm.message!, textAlign: TextAlign.center, style: AppTypography.body.copyWith(color: scene.message)),
              ],
            ],
          ),
        ),
      );
    }

    var primary = _primary;
    // Sem internet: botão de contorno claro sobre o palco escuro (prévia 04, `.btn.glass`).
    if (primary != null && vm.kind == StateViewKind.noInternet) {
      primary = primary.copyWith(style: ActionButtonStyle.glass, expand: false);
    }
    return _onScene(
      scene.background,
      Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(AppSpacing.xl),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              AbsorbPointer(
                child: StateAnimationView(
                  id: _playing,
                  dimension: StateViewComponent.animationSize,
                  playToken: _token,
                  onMark: _onMark,
                  onCompleted: _onCompleted,
                ),
              ),
              const SizedBox(height: AppSpacing.md),
              if (vm.title != null)
                Text(
                  vm.title!,
                  textAlign: TextAlign.center,
                  style: AppTypography.headline.copyWith(color: scene.title),
                ),
              if (vm.message != null) ...[
                const SizedBox(height: AppSpacing.xs),
                Text(
                  vm.message!,
                  textAlign: TextAlign.center,
                  style: AppTypography.body.copyWith(color: scene.message),
                ),
              ],
              if (primary != null) ...[
                const SizedBox(height: AppSpacing.lg),
                ActionButtonComponent(viewModel: primary),
              ],
              if (vm.secondaryAction != null) ...[
                const SizedBox(height: AppSpacing.sm),
                ActionButtonComponent(viewModel: vm.secondaryAction!),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
