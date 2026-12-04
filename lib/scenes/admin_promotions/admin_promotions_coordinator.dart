import '../../app/admin_scene.dart';
import '../../app/app_navigator.dart';
import '../admin_coupons/admin_coupons_factory.dart';

abstract interface class AdminPromotionsCoordinator implements AdminSceneCoordinator {
  Future<void> openCoupons();
}

class DefaultAdminPromotionsCoordinator with DefaultAdminSceneCoordinator implements AdminPromotionsCoordinator {
  @override
  Future<void> openCoupons() => AppNavigator.push<void>(AdminCouponsFactory.make());
}
