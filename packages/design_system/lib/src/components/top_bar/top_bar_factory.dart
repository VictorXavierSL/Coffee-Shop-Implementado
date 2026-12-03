import 'package:flutter/widgets.dart';

import '../action_button/action_button_factory.dart';
import 'top_bar_view_model.dart';

abstract final class TopBarFactory {
  /// Voltar + título.
  static TopBarViewModel back({required String title, VoidCallback? onBack}) {
    return TopBarViewModel(title: title, leading: ActionButtonFactory.back(onPressed: onBack));
  }

  /// Só o título: telas de aba (Catálogo, Favoritos), em que a barra inferior faz a navegação.
  static TopBarViewModel title({required String title}) => TopBarViewModel(title: title);

  /// Voltar + título + favoritar (tela Detail).
  static TopBarViewModel detail({
    required String title,
    required bool isFavorite,
    VoidCallback? onBack,
    VoidCallback? onFavorite,
  }) {
    return TopBarViewModel(
      title: title,
      leading: ActionButtonFactory.back(onPressed: onBack),
      trailing: ActionButtonFactory.favorite(isFavorite: isFavorite, onPressed: onFavorite),
    );
  }
}
