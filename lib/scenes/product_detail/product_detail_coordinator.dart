import 'package:design_system/design_system.dart';

import '../../app/app_navigator.dart';
import '../../app/session_expired.dart';
import '../cart_panel/cart_panel_factory.dart';
import '../order/order_factory.dart';

abstract interface class ProductDetailCoordinator {
  void back();
  void goToOrder();
  void showMessage(AppMessageViewModel message);

  /// Ícone da sacola no topo (007 D-C): painel lateral do carrinho.
  void openCartPanel();

  /// `401 unauthorized` (spec 004 B5): apaga só a sessão (o carrinho fica) e vai ao login.
  void sessionExpired();
}

class DefaultProductDetailCoordinator implements ProductDetailCoordinator {
  @override
  void back() => AppNavigator.pop<void>();

  /// Substitui o Detail pelo Order: ao voltar do pedido, o usuário cai na Home.
  @override
  void goToOrder() => AppNavigator.replace(OrderFactory.make());

  @override
  void showMessage(AppMessageViewModel message) => AppNavigator.showAppMessage(message);

  @override
  void openCartPanel() => CartPanelSceneFactory.show();

  @override
  void sessionExpired() => goToLoginAfterSessionExpired();
}
