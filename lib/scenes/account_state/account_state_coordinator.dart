import 'package:core/core.dart';
import 'package:design_system/design_system.dart';

import '../../app/app_navigator.dart';
import '../../app/post_login_router.dart';
import '../login/login_factory.dart';

abstract interface class AccountStateCoordinator {
  /// A análise terminou e a entrada deu certo: segue a fila pós-login.
  void signedIn(User user);
  void goToLogin();
  void showMessage(AppMessageViewModel message);
}

class DefaultAccountStateCoordinator implements AccountStateCoordinator {
  @override
  void signedIn(User user) => PostLoginRouter.continueWith(user);

  @override
  void goToLogin() => AppNavigator.resetTo(LoginFactory.make());

  @override
  void showMessage(AppMessageViewModel message) => AppNavigator.showAppMessage(message);
}
