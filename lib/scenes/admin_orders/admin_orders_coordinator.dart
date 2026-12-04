import 'package:design_system/design_system.dart';

import '../../app/app_navigator.dart';
import '../../app/session_expired.dart';
import '../admin_order_detail/admin_order_detail_factory.dart';

abstract interface class AdminOrdersCoordinator {
  void openOrder(String id);
  void close();
  void showMessage(AppMessageViewModel message);
  void accessDenied();
  void sessionExpired();
}

class DefaultAdminOrdersCoordinator implements AdminOrdersCoordinator {
  @override
  void openOrder(String id) => AppNavigator.push<void>(AdminOrderDetailFactory.make(id));

  @override
  void close() => AppNavigator.pop<void>();

  @override
  void showMessage(AppMessageViewModel message) => AppNavigator.showAppMessage(message);

  @override
  void accessDenied() => goToLoginAfterAccessDenied();

  @override
  void sessionExpired() => goToLoginAfterSessionExpired();
}
