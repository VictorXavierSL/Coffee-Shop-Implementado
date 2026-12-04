import 'package:design_system/design_system.dart';

import '../../app/admin_scene.dart';
import '../../app/app_navigator.dart';
import '../courier_delivery/courier_delivery_factory.dart';
import '../login/login_factory.dart';

abstract interface class CourierHomeCoordinator implements AdminSceneCoordinator {
  /// Abre a entrega; volta quando a pessoa fecha a tela.
  Future<void> openDelivery(String orderId);
  void loggedOut();
}

class DefaultCourierHomeCoordinator with DefaultAdminSceneCoordinator implements CourierHomeCoordinator {
  @override
  Future<void> openDelivery(String orderId) => AppNavigator.push<void>(CourierDeliveryFactory.make(orderId: orderId));

  @override
  void loggedOut() => AppNavigator.resetTo(LoginFactory.make());

  @override
  void showMessage(AppMessageViewModel message) => AppNavigator.showAppMessage(message);
}
