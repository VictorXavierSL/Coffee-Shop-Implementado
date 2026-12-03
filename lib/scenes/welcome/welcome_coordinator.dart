import 'package:core/core.dart';

import '../../app/app_navigator.dart';
import '../../app/inter_screens/inter_screen_texts.dart';
import '../../app/post_login_router.dart';
import '../legal_document/legal_document_factory.dart';
import '../login/login_factory.dart';
import '../login/provider_sheet.dart';
import '../password/password_factory.dart';

abstract interface class WelcomeCoordinator {
  void signedIn(User user);

  /// Sessão vencida de conta com senha: a tela de senha com a mesma foto e nome.
  void askPassword(RememberedAccount account, {bool expired = false});

  /// Sessão vencida de conta Google/Apple: repete a folha de autorização (FR-017). `false` =
  /// cancelou.
  Future<bool> authorize(AuthProvider provider);
  void goToLogin();

  /// Termos, Política ou Créditos do rodapé, sem login (021-A T013).
  void openDocument(LegalType type);
}

class DefaultWelcomeCoordinator implements WelcomeCoordinator {
  @override
  void signedIn(User user) => PostLoginRouter.continueWith(user);

  @override
  void askPassword(RememberedAccount account, {bool expired = false}) => AppNavigator.push<void>(
      PasswordFactory.make(account, reason: expired ? InterScreenTexts.sessionEnded : null));

  @override
  Future<bool> authorize(AuthProvider provider) => showProviderSheet(provider);

  @override
  void goToLogin() => AppNavigator.resetTo(LoginFactory.make());

  @override
  void openDocument(LegalType type) => AppNavigator.push<void>(LegalDocumentFactory.make(type));
}
