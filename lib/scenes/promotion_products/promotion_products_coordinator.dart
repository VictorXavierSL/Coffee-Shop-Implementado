import 'package:design_system/design_system.dart';

import '../../app/app_navigator.dart';
import '../../app/session_expired.dart';
import '../cart_panel/cart_panel_factory.dart';
import '../product_detail/product_detail_factory.dart';

abstract interface class PromotionProductsCoordinator {
  void back();
  void goToProductDetail(String productId);
  void showMessage(AppMessageViewModel message);
  void sessionExpired();
  void openCartPanel();
}

class DefaultPromotionProductsCoordinator implements PromotionProductsCoordinator {
  @override
  void back() => AppNavigator.pop<void>();

  @override
  void goToProductDetail(String productId) => AppNavigator.push<void>(ProductDetailFactory.make(productId));

  @override
  void showMessage(AppMessageViewModel message) => AppNavigator.showAppMessage(message);

  @override
  void sessionExpired() => goToLoginAfterSessionExpired();

  @override
  void openCartPanel() => CartPanelSceneFactory.show();
}
