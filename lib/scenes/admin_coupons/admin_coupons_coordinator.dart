import '../../app/admin_scene.dart';
import '../../app/app_navigator.dart';
import '../admin_coupon_form/admin_coupon_form_factory.dart';

abstract interface class AdminCouponsCoordinator implements AdminSceneCoordinator {
  /// Abre o formulário ([couponId] nulo = novo); termina quando a pessoa volta.
  Future<void> openCoupon(String? couponId);
}

class DefaultAdminCouponsCoordinator with DefaultAdminSceneCoordinator implements AdminCouponsCoordinator {
  @override
  Future<void> openCoupon(String? couponId) => AppNavigator.push<void>(AdminCouponFormFactory.make(couponId: couponId));
}
