import 'package:design_system/design_system.dart';

import '../scenes/login/login_factory.dart';
import '../scenes/password/password_factory.dart';
import '../scenes/terms_acceptance/terms_acceptance_factory.dart';
import 'app_dependencies.dart';
import 'app_navigator.dart';
import 'inter_screens/inter_screen_controller.dart';
import 'inter_screens/inter_screen_texts.dart';

/// `401` no meio do uso, sem conta lembrada (spec 004 research B5): apaga só a sessão (o carrinho
/// fica), avisa "Sessão expirada. Entre novamente." e vai ao login completo.
void goToLoginAfterSessionExpired() {
  AppDependencies.instance.authRepository.clearSession();
  AppNavigator.showAppMessage(AppMessageFactory.info(InterScreenTexts.sessionExpired));
  AppNavigator.resetTo(LoginFactory.make());
}

/// Liga os ganchos das inter telas (005 US5 e 021-A US2):
/// - `401` no meio do uso com conta lembrada → a tela de senha **por cima**; ao entrar, ela fecha
///   e a ação da tela de baixo é repetida (recarrega).
/// - `403 terms_acceptance_required` → a tela de aceite por cima; depois do aceite, repete.
void installSessionHooks() {
  InterScreenEnvironment.reauthenticate = () async {
    final auth = AppDependencies.instance.authRepository;
    auth.clearSession();
    final account = await auth.remembered().catchError((Object _) => null);
    if (account == null) return false;
    final ok = await AppNavigator.push<bool>(
        PasswordFactory.make(account, overlay: true, reason: InterScreenTexts.sessionEnded));
    return ok ?? false;
  };
  InterScreenEnvironment.acceptTerms = () async {
    final ok = await AppNavigator.push<bool>(
        TermsAcceptanceFactory.make(onAccepted: (_) => AppNavigator.pop<bool>(true)));
    return ok ?? false;
  };
}
