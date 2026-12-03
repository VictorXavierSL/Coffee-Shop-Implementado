import 'package:core/core.dart';

import '../../app/app_navigator.dart';
import '../../app/inter_screens/inter_screen_texts.dart';
import '../../app/post_login_router.dart';
import '../login/login_factory.dart';
import '../password/password_factory.dart';

abstract interface class WelcomeCoordinator {
  void signedIn(User user);

  /// Sessão vencida: a tela de senha (ou o provedor) com a mesma foto e nome.
  void askPassword(RememberedAccount account, {bool expired = false});
  void goToLogin();
}

class DefaultWelcomeCoordinator implements WelcomeCoordinator {
  @override
  void signedIn(User user) => PostLoginRouter.continueWith(user);

  @override
  void askPassword(RememberedAccount account, {bool expired = false}) => AppNavigator.push<void>(
      PasswordFactory.make(account, reason: expired ? InterScreenTexts.sessionEnded : null));

  @override
  void goToLogin() => AppNavigator.resetTo(LoginFactory.make());
}
