import 'package:core/core.dart';

import '../../app/app_navigator.dart';
import '../../app/session_expired.dart' as app;
import '../../app/post_login_router.dart';
import '../login/login_factory.dart';
import '../onboarding/onboarding_factory.dart';
import '../welcome/welcome_factory.dart';

abstract interface class LaunchCoordinator {
  void goToOnboarding();

  /// Sessão válida: segue a fila pós-login (termos, endereço, Home).
  void signedIn(User user);

  /// Conta lembrada neste aparelho (005 US5).
  void goToWelcome(RememberedAccount account);

  /// Login completo (024: conta ADM ou entregador não é lembrada).
  void goToLogin();

  /// Perfil em análise ou bloqueado (030).
  void goToAccountState(ApiException error);
}

class DefaultLaunchCoordinator implements LaunchCoordinator {
  @override
  void goToOnboarding() => AppNavigator.resetTo(OnboardingFactory.make());

  @override
  void signedIn(User user) => PostLoginRouter.continueWith(user);

  @override
  void goToWelcome(RememberedAccount account) => AppNavigator.resetTo(WelcomeFactory.make(account));

  @override
  void goToLogin() => AppNavigator.resetTo(LoginFactory.make());

  @override
  void goToAccountState(ApiException error) => app.goToAccountState(error);
}
