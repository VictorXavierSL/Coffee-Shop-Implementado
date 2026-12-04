import 'package:flutter/material.dart';

import '../../sound/app_sounds.dart';
import 'action_button_view_model.dart';

/// Factory: centraliza TODAS as combinações válidas de botão do Figma.
///
/// Telas nunca montam um [ActionButtonViewModel] "na mão": pedem uma
/// variante pelo nome do papel que ela cumpre.
abstract final class ActionButtonFactory {
  /// Botão principal largo — "Get Started", "Buy Now", "Order", "Entrar".
  static ActionButtonViewModel primary({
    required String label,
    VoidCallback? onPressed,
    bool isEnabled = true,
    bool isLoading = false,
    bool expand = true,
    TapKind? sound,
  }) {
    return ActionButtonViewModel(
      label: label,
      sound: sound,
      onPressed: onPressed,
      isEnabled: isEnabled,
      isLoading: isLoading,
      expand: expand,
    );
  }

  /// Ação alternativa em superfície escura.
  static ActionButtonViewModel secondary({
    required String label,
    VoidCallback? onPressed,
    bool isEnabled = true,
    bool isLoading = false,
    bool expand = true,
    TapKind? sound,
  }) {
    return ActionButtonViewModel(
      label: label,
      sound: sound,
      style: ActionButtonStyle.secondary,
      onPressed: onPressed,
      isEnabled: isEnabled,
      isLoading: isLoading,
      expand: expand,
    );
  }

  /// Pílula pequena com contorno — "Edit Address", "Add Note".
  static ActionButtonViewModel outline({
    required String label,
    IconData? icon,
    VoidCallback? onPressed,
    TapKind? sound,
  }) {
    return ActionButtonViewModel(
      label: label,
      sound: sound,
      icon: icon,
      style: ActionButtonStyle.outline,
      size: ActionButtonSize.small,
      onPressed: onPressed,
    );
  }

  /// Botão "+" do card de produto (32×32, raio 8).
  static ActionButtonViewModel addItem({VoidCallback? onPressed, bool isEnabled = true}) {
    return ActionButtonViewModel(
      icon: Icons.add_rounded,
      sound: TapKind.adicionar,
      size: ActionButtonSize.small,
      onPressed: onPressed,
      isEnabled: isEnabled,
      semanticLabel: 'Adicionar ao carrinho',
    );
  }

  /// Botão de filtro ao lado da busca (52×52, raio 12).
  static ActionButtonViewModel filter({VoidCallback? onPressed}) {
    return ActionButtonViewModel(
      icon: Icons.tune_rounded,
      size: ActionButtonSize.large,
      onPressed: onPressed,
      semanticLabel: 'Filtrar',
    );
  }

  /// Voltar no cabeçalho.
  static ActionButtonViewModel back({VoidCallback? onPressed}) {
    return ActionButtonViewModel(
      icon: Icons.arrow_back_ios_new_rounded,
      sound: TapKind.voltar,
      style: ActionButtonStyle.ghost,
      size: ActionButtonSize.medium,
      onPressed: onPressed,
      semanticLabel: 'Voltar',
    );
  }

  /// Favoritar no cabeçalho do Detail.
  static ActionButtonViewModel favorite({
    required bool isFavorite,
    VoidCallback? onPressed,
  }) {
    return ActionButtonViewModel(
      icon: isFavorite ? Icons.favorite_rounded : Icons.favorite_border_rounded,
      style: ActionButtonStyle.ghost,
      size: ActionButtonSize.medium,
      onPressed: onPressed,
      semanticLabel: isFavorite ? 'Remover dos favoritos' : 'Favoritar',
    );
  }

  /// Ícone genérico sem fundo (ex.: sair, alternar tema).
  static ActionButtonViewModel ghostIcon({
    required IconData icon,
    required String semanticLabel,
    VoidCallback? onPressed,
  }) {
    return ActionButtonViewModel(
      icon: icon,
      style: ActionButtonStyle.ghost,
      size: ActionButtonSize.medium,
      onPressed: onPressed,
      semanticLabel: semanticLabel,
    );
  }

  /// Sacola com o número de unidades (007 D-C): abre o painel lateral do carrinho. [onHero] = sobre
  /// o cabeçalho escuro da Home.
  static ActionButtonViewModel bag({required int count, VoidCallback? onPressed, bool onHero = false}) {
    return ActionButtonViewModel(
      icon: Icons.shopping_bag_outlined,
      style: onHero ? ActionButtonStyle.hero : ActionButtonStyle.ghost,
      size: ActionButtonSize.medium,
      onPressed: onPressed,
      badgeCount: count,
      semanticLabel: count == 0 ? 'Sacola vazia' : 'Sacola com $count ${count == 1 ? 'item' : 'itens'}',
    );
  }

  /// Ícone sobre o cabeçalho escuro da Home (tema, sair).
  static ActionButtonViewModel heroIcon({
    required IconData icon,
    required String semanticLabel,
    VoidCallback? onPressed,
  }) {
    return ActionButtonViewModel(
      icon: icon,
      style: ActionButtonStyle.hero,
      size: ActionButtonSize.medium,
      onPressed: onPressed,
      semanticLabel: semanticLabel,
    );
  }

  /// Botão de leite sobre o café ou a fumaça (prévia 04, `.btn.milk`): ação principal do resultado
  /// do pagamento. [onSmoke] = texto vermelho, sobre a fumaça.
  static ActionButtonViewModel milk({required String label, VoidCallback? onPressed, bool onSmoke = false}) {
    return ActionButtonViewModel(
      label: label,
      style: onSmoke ? ActionButtonStyle.milkOnSmoke : ActionButtonStyle.milk,
      onPressed: onPressed,
    );
  }

  /// Botão de contorno claro sobre fundo escuro (prévia 04, `.btn.glass`): ação secundária do
  /// pagamento e "Tentar novamente" do sem internet.
  static ActionButtonViewModel glass({required String label, VoidCallback? onPressed, bool expand = true}) {
    return ActionButtonViewModel(
      label: label,
      style: ActionButtonStyle.glass,
      onPressed: onPressed,
      expand: expand,
    );
  }
}
