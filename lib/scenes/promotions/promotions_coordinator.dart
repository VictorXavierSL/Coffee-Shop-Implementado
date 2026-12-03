import 'package:core/core.dart';
import 'package:design_system/design_system.dart';

import '../../app/app_navigator.dart';
import '../../app/session_expired.dart';
import '../cart_panel/cart_panel_factory.dart';
import '../promotion_products/promotion_products_factory.dart';

abstract interface class PromotionsCoordinator {
  void back();

  /// "Ver cafés" (022-A R9): os cafés participantes.
  void goToPromotionProducts(Promotion promotion);
  void showMessage(AppMessageViewModel message);
  void sessionExpired();
  void openCartPanel();
}

class DefaultPromotionsCoordinator implements PromotionsCoordinator {
  @override
  void back() => AppNavigator.pop<void>();

  @override
  void goToPromotionProducts(Promotion promotion) =>
      AppNavigator.push<void>(PromotionProductsFactory.make(promotion));

  @override
  void showMessage(AppMessageViewModel message) => AppNavigator.showAppMessage(message);

  @override
  void sessionExpired() => goToLoginAfterSessionExpired();

  @override
  void openCartPanel() => CartPanelSceneFactory.show();
}
