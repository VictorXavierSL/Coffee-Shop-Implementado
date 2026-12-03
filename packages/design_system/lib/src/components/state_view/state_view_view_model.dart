import 'package:flutter/widgets.dart';

import '../../animations/state_animation_id.dart';
import '../action_button/action_button_view_model.dart';

/// Tipos de tela de estado (spec 003 data-model).
enum StateViewKind { loading, empty, error, notFound, unavailable, serverDown, noInternet }

/// Estados de tela "não feliz": carregando, vazio, erro, não encontrado, indisponível, fora do ar
/// e sem internet. Os textos vêm da ViewModel da cena (FR-007).
@immutable
class StateViewViewModel {
  const StateViewViewModel({
    required this.kind,
    this.title,
    this.message,
    this.action,
    this.secondaryAction,
    this.animationId,
    this.compact = false,
    this.onRetry,
    this.onRecovered,
    this.networkRestored = false,
  });

  final StateViewKind kind;
  final String? title;
  final String? message;

  /// Ação principal. Com [onRetry], o toque dispara a recuperação animada.
  final ActionButtonViewModel? action;
  final ActionButtonViewModel? secondaryAction;

  /// Animação; `null` = a padrão do [kind] ([defaultAnimation]).
  final StateAnimationId? animationId;

  /// Só `loading`: versão compacta (loading parcial da 004).
  final bool compact;

  /// Recuperação animada (003 A6): `true` = deu certo (recuperação + café passando e então
  /// [onRecovered]); `false` = animação de falha e fica na mesma tela.
  final Future<bool> Function()? onRetry;

  /// Chamado quando o café cobre a tela depois da recuperação: a cena troca o conteúdo.
  final VoidCallback? onRecovered;

  /// Só `noInternet`: a rede voltou — toca `no_internet_return`, o café passa e chama
  /// [onRecovered].
  final bool networkRestored;

  StateAnimationId get animation => animationId ?? defaultAnimation(kind);

  static StateAnimationId defaultAnimation(StateViewKind kind) => switch (kind) {
        StateViewKind.loading => StateAnimationId.coffeeSteaming,
        StateViewKind.error => StateAnimationId.coffeeSpilled,
        StateViewKind.serverDown => StateAnimationId.serverDown,
        StateViewKind.noInternet => StateAnimationId.noInternet,
        StateViewKind.empty || StateViewKind.notFound || StateViewKind.unavailable => StateAnimationId.cupEmpty,
      };

  /// Animações de recuperação (sucesso, falha) por animação de estado; `null` = sem recuperação.
  static (StateAnimationId, StateAnimationId?)? recoveryFor(StateAnimationId id) => switch (id) {
        StateAnimationId.coffeeSpilled => (StateAnimationId.coffeeSpilledRecover, StateAnimationId.coffeeSpilledRetryFail),
        StateAnimationId.serverDown => (StateAnimationId.serverDownRecover, StateAnimationId.serverDownRetryFail),
        StateAnimationId.cupEmpty => (StateAnimationId.cupEmptyRecover, null),
        _ => null,
      };

  StateViewViewModel copyWith({bool? networkRestored, ActionButtonViewModel? action}) => StateViewViewModel(
        kind: kind,
        title: title,
        message: message,
        action: action ?? this.action,
        secondaryAction: secondaryAction,
        animationId: animationId,
        compact: compact,
        onRetry: onRetry,
        onRecovered: onRecovered,
        networkRestored: networkRestored ?? this.networkRestored,
      );
}
