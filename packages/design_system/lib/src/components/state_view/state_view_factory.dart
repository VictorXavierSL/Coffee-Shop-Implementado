import 'package:flutter/widgets.dart';

import '../../animations/state_animation_id.dart';
import '../action_button/action_button_factory.dart';
import 'state_view_view_model.dart';

/// Uma variante por tipo de tela de estado (spec 003 T013). Os textos vêm da cena; os padrões
/// aqui são os do catálogo da 004.
abstract final class StateViewFactory {
  static const loading = StateViewViewModel(kind: StateViewKind.loading);

  /// Loading parcial (dentro de uma área da tela, 004).
  static const loadingCompact = StateViewViewModel(kind: StateViewKind.loading, compact: true);

  /// Loading em tela inteira com a frase do contexto (spec 004 FR-002, ex.: "Entrando…").
  static StateViewViewModel loadingWith(String label) => StateViewViewModel(kind: StateViewKind.loading, title: label);

  static StateViewViewModel empty({
    required String title,
    String? message,
    String? actionLabel,
    VoidCallback? onAction,
    StateAnimationId? animationId,
  }) {
    return StateViewViewModel(
      kind: StateViewKind.empty,
      animationId: animationId,
      title: title,
      message: message,
      action: actionLabel == null
          ? null
          : ActionButtonFactory.primary(label: actionLabel, onPressed: onAction, expand: false),
    );
  }

  /// Algo deu errado (xícara derramada). Com [onRetry], o "Tentar novamente" é animado.
  static StateViewViewModel error({
    required String message,
    VoidCallback? onRetry,
    String title = 'Algo deu errado',
    Future<bool> Function()? onAnimatedRetry,
    VoidCallback? onRecovered,
  }) {
    return StateViewViewModel(
      kind: StateViewKind.error,
      title: title,
      message: message,
      action: onRetry == null && onAnimatedRetry == null
          ? null
          : ActionButtonFactory.primary(label: 'Tentar novamente', onPressed: onRetry, expand: false),
      onRetry: onAnimatedRetry,
      onRecovered: onRecovered,
    );
  }

  /// Não encontrado (xícara vazia), com "Voltar ao cardápio".
  static StateViewViewModel notFound({
    String title = 'Não encontramos o que você procurava',
    String? message,
    String actionLabel = 'Voltar ao cardápio',
    VoidCallback? onAction,
  }) {
    return StateViewViewModel(
      kind: StateViewKind.notFound,
      title: title,
      message: message,
      action: onAction == null
          ? null
          : ActionButtonFactory.primary(label: actionLabel, onPressed: onAction, expand: false),
    );
  }

  /// Indisponível (xícara vazia). Com [onBackToMenu] animado, o café enche e passa.
  static StateViewViewModel unavailable({
    required String title,
    String? message,
    String actionLabel = 'Voltar ao cardápio',
    VoidCallback? onAction,
    Future<bool> Function()? onAnimatedAction,
    VoidCallback? onRecovered,
  }) {
    return StateViewViewModel(
      kind: StateViewKind.unavailable,
      title: title,
      message: message,
      action: ActionButtonFactory.primary(label: actionLabel, onPressed: onAction, expand: false),
      onRetry: onAnimatedAction,
      onRecovered: onRecovered,
    );
  }

  /// Fora do ar (xícara caindo do letreiro).
  static StateViewViewModel serverDown({
    String title = 'Servidor fora do ar',
    String message = 'Estamos com problemas para falar com a loja. Tente novamente em instantes.',
    VoidCallback? onRetry,
    Future<bool> Function()? onAnimatedRetry,
    VoidCallback? onRecovered,
  }) {
    return StateViewViewModel(
      kind: StateViewKind.serverDown,
      title: title,
      message: message,
      action: ActionButtonFactory.primary(label: 'Tentar novamente', onPressed: onRetry, expand: false),
      onRetry: onAnimatedRetry,
      onRecovered: onRecovered,
    );
  }

  /// Sem internet (Wi-Fi de vapor). Quando a rede volta, a cena passa [networkRestored].
  static StateViewViewModel noInternet({
    String title = 'Sem conexão com a internet',
    String message = 'Verifique o Wi-Fi ou os dados móveis.',
    VoidCallback? onRetry,
    bool networkRestored = false,
    VoidCallback? onRecovered,
  }) {
    return StateViewViewModel(
      kind: StateViewKind.noInternet,
      title: title,
      message: message,
      action: ActionButtonFactory.primary(label: 'Tentar novamente', onPressed: onRetry, expand: false),
      networkRestored: networkRestored,
      onRecovered: onRecovered,
    );
  }
}
