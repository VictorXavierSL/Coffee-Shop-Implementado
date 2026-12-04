import 'package:design_system/design_system.dart';

import '../../app/app_navigator.dart';
import '../../app/session_expired.dart';
import '../order/order_factory.dart';

abstract interface class MyCouponsCoordinator {
  void goToOrder();
  void close();
  void showMessage(AppMessageViewModel message);
  void sessionExpired();
}

class DefaultMyCouponsCoordinator implements MyCouponsCoordinator {
  @override
  void goToOrder() => AppNavigator.push<void>(OrderFactory.make());

  @override
  void close() => AppNavigator.pop<void>();

  @override
  void showMessage(AppMessageViewModel message) => AppNavigator.showAppMessage(message);

  @override
  void sessionExpired() => goToLoginAfterSessionExpired();
}
