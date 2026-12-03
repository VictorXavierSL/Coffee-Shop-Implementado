import 'package:design_system/design_system.dart';

import '../../app/app_navigator.dart';
import '../../app/session_expired.dart';
import '../home/home_factory.dart';

abstract interface class OrderTrackingCoordinator {
  void goToHome();
  void showMessage(AppMessageViewModel message);

  /// `401 unauthorized` (spec 004 B5): apaga só a sessão (o carrinho fica) e vai ao login.
  void sessionExpired();
}

class DefaultOrderTrackingCoordinator implements OrderTrackingCoordinator {
  @override
  void goToHome() => AppNavigator.resetTo(HomeFactory.make());

  @override
  void showMessage(AppMessageViewModel message) => AppNavigator.showAppMessage(message);

  @override
  void sessionExpired() => goToLoginAfterSessionExpired();
}
