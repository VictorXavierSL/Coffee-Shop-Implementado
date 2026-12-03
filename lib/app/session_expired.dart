import 'package:design_system/design_system.dart';

import '../scenes/login/login_factory.dart';
import 'app_dependencies.dart';
import 'app_navigator.dart';
import 'inter_screens/inter_screen_texts.dart';

/// `401 unauthorized` na onda 1 (spec 004 research B5): apaga só a sessão (o carrinho fica),
/// avisa "Sessão expirada. Entre novamente." e vai ao login. A tela de senha da conta lembrada
/// entra na onda 2 (005 US5), trocando só esta ação.
void goToLoginAfterSessionExpired() {
  AppDependencies.instance.authRepository.clearSession();
  AppNavigator.showAppMessage(AppMessageFactory.info(InterScreenTexts.sessionExpired));
  AppNavigator.resetTo(LoginFactory.make());
}
