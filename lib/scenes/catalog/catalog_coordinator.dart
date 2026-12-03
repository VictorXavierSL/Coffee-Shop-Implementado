import 'package:design_system/design_system.dart';

import '../../app/app_navigator.dart';
import '../../app/session_expired.dart';
import '../product_detail/product_detail_factory.dart';

abstract interface class CatalogCoordinator {
  void back();
  void goToProductDetail(String productId);
  void showMessage(AppMessageViewModel message);
  void sessionExpired();
}

class DefaultCatalogCoordinator implements CatalogCoordinator {
  @override
  void back() => AppNavigator.pop<void>();

  @override
  void goToProductDetail(String productId) => AppNavigator.push<void>(ProductDetailFactory.make(productId));

  @override
  void showMessage(AppMessageViewModel message) => AppNavigator.showAppMessage(message);

  @override
  void sessionExpired() => goToLoginAfterSessionExpired();
}
