import 'package:core/core.dart';

import '../../app/app_navigator.dart';
import '../../app/post_login_router.dart';
import '../onboarding/onboarding_factory.dart';
import '../welcome/welcome_factory.dart';

abstract interface class LaunchCoordinator {
  void goToOnboarding();

  /// Sessão válida: segue a fila pós-login (termos, endereço, Home).
  void signedIn(User user);

  /// Conta lembrada neste aparelho (005 US5).
  void goToWelcome(RememberedAccount account);
}

class DefaultLaunchCoordinator implements LaunchCoordinator {
  @override
  void goToOnboarding() => AppNavigator.resetTo(OnboardingFactory.make());

  @override
  void signedIn(User user) => PostLoginRouter.continueWith(user);

  @override
  void goToWelcome(RememberedAccount account) => AppNavigator.resetTo(WelcomeFactory.make(account));
}
