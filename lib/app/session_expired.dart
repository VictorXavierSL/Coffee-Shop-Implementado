import 'package:design_system/design_system.dart';

import 'package:core/core.dart';

import '../scenes/account_state/account_state_factory.dart';
import '../scenes/login/login_factory.dart';
import '../scenes/login/provider_sheet.dart';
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
  AppDependencies.instance.notificationPoller.stop(); // 020
  AppNavigator.showAppMessage(AppMessageFactory.info(InterScreenTexts.sessionExpired));
  AppNavigator.resetTo(LoginFactory.make());
}

/// Liga os ganchos das inter telas (005 US5 e 021-A US2):
/// - `401` no meio do uso com conta lembrada → a tela de senha **por cima** (conta Google/Apple:
///   a folha do provedor, sem tela de senha — FR-017); ao entrar, ela fecha e a ação da tela de
///   baixo é repetida (recarrega).
/// - `403 terms_acceptance_required` → a tela de aceite por cima; depois do aceite, repete.
void installSessionHooks() {
  InterScreenEnvironment.reauthenticate = () async {
    final auth = AppDependencies.instance.authRepository;
    auth.clearSession();
    final account = await auth.remembered().catchError((Object _) => null);
    if (account == null) return false;
    return reauthenticateWith(
      account,
      authorize: showProviderSheet,
      external: (provider) => auth.external(provider),
      askPassword: () async =>
          await AppNavigator.push<bool>(PasswordFactory.make(account, overlay: true, reason: InterScreenTexts.sessionEnded)) ??
          false,
    );
  };
  _installAcceptTerms();
  InterScreenEnvironment.accountRefused = goToAccountState; // 030
}

/// Volta a entrar sem sair da tela (separado para teste): conta com senha → [askPassword]; conta
/// Google/Apple → a folha ([authorize]) e o `POST /auth/external`. Cancelou ou falhou → `false`
/// (o controlador segue para o login completo).
Future<bool> reauthenticateWith(
  RememberedAccount account, {
  required Future<bool> Function(AuthProvider provider) authorize,
  required Future<Object?> Function(AuthProvider provider) external,
  required Future<bool> Function() askPassword,
}) async {
  if (account.provider == AuthProvider.password) return askPassword();
  if (!await authorize(account.provider)) return false;
  try {
    await external(account.provider);
    return true;
  } on ApiException {
    return false;
  }
}

void _installAcceptTerms() {
  InterScreenEnvironment.acceptTerms = () async {
    final ok = await AppNavigator.push<bool>(
        TermsAcceptanceFactory.make(onAccepted: (_) => AppNavigator.pop<bool>(true)));
    return ok ?? false;
  };
}

/// `403 forbidden` numa rota de ADM (024): a conta perdeu o papel ou a sessão não é de ADM. Apaga a
/// sessão, avisa "Acesso negado." e vai ao login completo.
void goToLoginAfterAccessDenied() {
  AppDependencies.instance.authRepository.clearSession();
  AppNavigator.showAppMessage(AppMessageFactory.error(InterScreenTexts.forbidden));
  AppNavigator.resetTo(LoginFactory.make());
}

/// Perfil em análise ou bloqueado (030): esquece a sessão e a conta lembrada, para as notificações
/// e abre a tela da situação (sem volta).
void goToAccountState(ApiException error, {Future<User> Function()? retry}) {
  final deps = AppDependencies.instance;
  deps.authRepository.forgetAccount();
  deps.notificationPoller.stop();
  AppNavigator.resetTo(AccountStateFactory.make(error, retry: retry));
}
