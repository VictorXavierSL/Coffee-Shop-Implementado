import '../../app/admin_scene.dart';
import '../../app/app_navigator.dart';
import '../admin_categories/admin_categories_factory.dart';
import '../admin_extras/admin_extras_factory.dart';
import '../admin_product_form/admin_product_form_factory.dart';

abstract interface class AdminMenuItemsCoordinator implements AdminSceneCoordinator {
  /// Abre o formulário (novo quando [productId] é nulo); termina quando a pessoa volta.
  Future<void> openProduct(String? productId);
  Future<void> openCategories();
  Future<void> openExtras();
}

class DefaultAdminMenuItemsCoordinator with DefaultAdminSceneCoordinator implements AdminMenuItemsCoordinator {
  @override
  Future<void> openProduct(String? productId) => AppNavigator.push<void>(AdminProductFormFactory.make(productId: productId));

  @override
  Future<void> openCategories() => AppNavigator.push<void>(AdminCategoriesFactory.make());

  @override
  Future<void> openExtras() => AppNavigator.push<void>(AdminExtrasFactory.make());
}
