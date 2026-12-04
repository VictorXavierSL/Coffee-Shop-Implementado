import 'package:flutter/widgets.dart';

import '../../sound/app_sounds.dart';

/// Estilo visual do botão de ação.
///
/// - [primary]   → sólido, cor de marca ("Get Started", "Buy Now", "Order", "+").
/// - [secondary] → sólido, superfície escura (ação alternativa).
/// - [outline]   → pílula com contorno ("Edit Address", "Add Note").
/// - [ghost]     → sem fundo (voltar e favoritar no cabeçalho).
/// - [hero]      → superfície do cabeçalho escuro da Home (mesma do campo de busca).
/// `milk`, `milkOnSmoke` e `glass` são os botões sobre o café ou a fumaça (prévia 04: `.btn.milk`,
/// `.btn.glass`); `glass` também vale sobre o palco escuro (sem internet).
enum ActionButtonStyle { primary, secondary, outline, ghost, hero, milk, milkOnSmoke, glass }

enum ActionButtonSize { small, medium, large }

/// Dados + estado de UM botão.
///
/// O clique é DELEGADO: o botão não sabe o que acontece ao ser tocado,
/// apenas chama [onPressed], que vem da ViewModel da cena.
@immutable
class ActionButtonViewModel {
  const ActionButtonViewModel({
    this.label,
    this.icon,
    this.style = ActionButtonStyle.primary,
    this.size = ActionButtonSize.large,
    this.isEnabled = true,
    this.isLoading = false,
    this.expand = false,
    this.onPressed,
    this.semanticLabel,
    this.badgeCount = 0,
    this.sound,
  }) : assert(label != null || icon != null, 'Informe label e/ou icon.');

  final String? label;
  final IconData? icon;
  final ActionButtonStyle style;
  final ActionButtonSize size;
  final bool isEnabled;
  final bool isLoading;

  /// Ocupa toda a largura disponível.
  final bool expand;
  final VoidCallback? onPressed;

  /// Texto para leitores de tela (obrigatório na prática para botões só de ícone).
  final String? semanticLabel;

  /// Número no canto do ícone (sacola, 007 D-C); 0 esconde.
  final int badgeCount;

  /// Tipo do som de toque (012 FR-012); `null` = pelo estilo do botão.
  final TapKind? sound;

  /// Tipo usado: o explícito ou o do estilo (sólido = primário, contorno = secundário, ícone = ícone).
  TapKind get tapKind =>
      sound ??
      switch (style) {
        ActionButtonStyle.primary || ActionButtonStyle.milk || ActionButtonStyle.milkOnSmoke => TapKind.primario,
        ActionButtonStyle.ghost || ActionButtonStyle.hero => isIconOnly ? TapKind.icone : TapKind.secundario,
        _ => TapKind.secundario,
      };

  bool get isIconOnly => label == null;

  bool get isInteractive => isEnabled && !isLoading && onPressed != null;

  ActionButtonViewModel copyWith({
    String? label,
    IconData? icon,
    ActionButtonStyle? style,
    ActionButtonSize? size,
    bool? isEnabled,
    bool? isLoading,
    bool? expand,
    VoidCallback? onPressed,
    String? semanticLabel,
    int? badgeCount,
  }) {
    return ActionButtonViewModel(
      label: label ?? this.label,
      icon: icon ?? this.icon,
      style: style ?? this.style,
      size: size ?? this.size,
      isEnabled: isEnabled ?? this.isEnabled,
      isLoading: isLoading ?? this.isLoading,
      expand: expand ?? this.expand,
      onPressed: onPressed ?? this.onPressed,
      semanticLabel: semanticLabel ?? this.semanticLabel,
      badgeCount: badgeCount ?? this.badgeCount,
      sound: sound,
    );
  }
}
