import 'package:design_system/design_system.dart';

import '../../app/app_navigator.dart';
import '../../app/session_expired.dart';
import '../product_detail/product_detail_factory.dart';

abstract interface class FavoritesCoordinator {
  /// Voltar e "Ver cardápio" (volta à Home).
  void back();
  void goToProductDetail(String productId);
  void showMessage(AppMessageViewModel message);
  void sessionExpired();
}

class DefaultFavoritesCoordinator implements FavoritesCoordinator {
  @override
  void back() => AppNavigator.pop<void>();

  @override
  void goToProductDetail(String productId) => AppNavigator.push<void>(ProductDetailFactory.make(productId));

  @override
  void showMessage(AppMessageViewModel message) => AppNavigator.showAppMessage(message);

  @override
  void sessionExpired() => goToLoginAfterSessionExpired();
}
