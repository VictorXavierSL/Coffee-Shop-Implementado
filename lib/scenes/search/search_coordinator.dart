import 'package:design_system/design_system.dart';

import '../../app/app_navigator.dart';
import '../../app/session_expired.dart';
import '../cart_panel/cart_panel_factory.dart';
import '../product_detail/product_detail_factory.dart';

abstract interface class SearchCoordinator {
  void back();
  void goToProductDetail(String productId);

  /// "Ver catálogo" da busca vazia ou sem resultado (031 R9): volta à Home, que abre a aba.
  void goToCatalog();
  void showMessage(AppMessageViewModel message);
  void sessionExpired();

  /// Ícone da sacola no topo (007 D-C): painel lateral do carrinho.
  void openCartPanel();
}

class DefaultSearchCoordinator implements SearchCoordinator {
  @override
  void back() => AppNavigator.pop<bool>(false);

  @override
  void goToProductDetail(String productId) => AppNavigator.push<void>(ProductDetailFactory.make(productId));

  @override
  void goToCatalog() => AppNavigator.pop<bool>(true);

  @override
  void showMessage(AppMessageViewModel message) => AppNavigator.showAppMessage(message);

  @override
  void sessionExpired() => goToLoginAfterSessionExpired();

  @override
  void openCartPanel() => CartPanelSceneFactory.show();
}
