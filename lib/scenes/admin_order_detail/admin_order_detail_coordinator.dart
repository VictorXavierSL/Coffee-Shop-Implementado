import 'package:design_system/design_system.dart';

import '../../app/app_navigator.dart';
import '../../app/session_expired.dart';

abstract interface class AdminOrderDetailCoordinator {
  void close();
  void showMessage(AppMessageViewModel message);
  void accessDenied();
  void sessionExpired();
}

class DefaultAdminOrderDetailCoordinator implements AdminOrderDetailCoordinator {
  @override
  void close() => AppNavigator.pop<void>();

  @override
  void showMessage(AppMessageViewModel message) => AppNavigator.showAppMessage(message);

  @override
  void accessDenied() => goToLoginAfterAccessDenied();

  @override
  void sessionExpired() => goToLoginAfterSessionExpired();
}
