import 'package:core/core.dart';

import '../../app/app_navigator.dart';
import '../../app/session_expired.dart';
import '../admin_audit/admin_audit_factory.dart';
import '../admin_demo/admin_demo_factory.dart';
import '../admin_orders/admin_orders_factory.dart';
import '../login/login_factory.dart';

abstract interface class AdminHomeCoordinator {
  void openOrders(AdminOrderFilter filter);
  void openAudit();
  void openDemo();
  void loggedOut();
  void accessDenied();
  void sessionExpired();
}

class DefaultAdminHomeCoordinator implements AdminHomeCoordinator {
  @override
  void openOrders(AdminOrderFilter filter) => AppNavigator.push<void>(AdminOrdersFactory.make(filter: filter));

  @override
  void openAudit() => AppNavigator.push<void>(AdminAuditFactory.make());

  @override
  void openDemo() => AppNavigator.push<void>(AdminDemoFactory.make());

  @override
  void loggedOut() => AppNavigator.resetTo(LoginFactory.make());

  @override
  void accessDenied() => goToLoginAfterAccessDenied();

  @override
  void sessionExpired() => goToLoginAfterSessionExpired();
}
