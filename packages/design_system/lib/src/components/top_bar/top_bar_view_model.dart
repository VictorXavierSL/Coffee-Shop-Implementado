import 'package:flutter/widgets.dart';

import '../action_button/action_button_view_model.dart';

/// Cabeçalho de tela interna: voltar · título · ação (Figma: "Detail", "Order").
@immutable
class TopBarViewModel {
  const TopBarViewModel({required this.title, this.leading, this.trailing, this.bag});

  final String title;
  final ActionButtonViewModel? leading;
  final ActionButtonViewModel? trailing;

  /// Sacola com o número de unidades (007 D-C), à direita, antes de [trailing]: abre o painel.
  final ActionButtonViewModel? bag;

  TopBarViewModel withBag(ActionButtonViewModel? bag) =>
      TopBarViewModel(title: title, leading: leading, trailing: trailing, bag: bag);
}
