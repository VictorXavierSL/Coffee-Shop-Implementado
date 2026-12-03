import 'package:design_system/design_system.dart';

import '../../app/app_navigator.dart';
import '../../app/session_expired.dart';
import '../catalog/catalog_factory.dart';
import '../product_detail/product_detail_factory.dart';

abstract interface class SearchCoordinator {
  void back();
  void goToProductDetail(String productId);

  /// "Ver catálogo" da busca vazia ou sem resultado (031 R9).
  void goToCatalog();
  void showMessage(AppMessageViewModel message);
  void sessionExpired();
}

class DefaultSearchCoordinator implements SearchCoordinator {
  @override
  void back() => AppNavigator.pop<void>();

  @override
  void goToProductDetail(String productId) => AppNavigator.push<void>(ProductDetailFactory.make(productId));

  @override
  void goToCatalog() => AppNavigator.replace(CatalogFactory.make());

  @override
  void showMessage(AppMessageViewModel message) => AppNavigator.showAppMessage(message);

  @override
  void sessionExpired() => goToLoginAfterSessionExpired();
}
