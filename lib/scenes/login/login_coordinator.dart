import 'package:core/core.dart';
import 'package:design_system/design_system.dart';

import '../../app/app_navigator.dart';
import '../../app/post_login_router.dart';
import '../legal_document/legal_document_factory.dart';
import '../password_recovery/password_recovery_factory.dart';
import '../register/register_factory.dart';
import 'provider_sheet.dart';

abstract interface class LoginCoordinator {
  /// Depois de entrar: aceite (021-A), endereço (014-A) e Home, pelo `PostLoginRouter`.
  void signedIn(User user);
  void openRegister();
  Future<String?> openRecovery(String identifier);
  void openDocument(LegalType type);

  /// Folha de autorização simulada do Google/Apple (005 US3). `true` = a pessoa autorizou.
  Future<bool> authorize(AuthProvider provider);
  void showError(String message);
  void showInfo(String message);
}

class DefaultLoginCoordinator implements LoginCoordinator {
  @override
  void signedIn(User user) => PostLoginRouter.continueWith(user);

  @override
  void openRegister() => AppNavigator.push<void>(RegisterFactory.make());

  @override
  Future<String?> openRecovery(String identifier) =>
      AppNavigator.push<String>(PasswordRecoveryFactory.make(identifier: identifier));

  @override
  void openDocument(LegalType type) => AppNavigator.push<void>(LegalDocumentFactory.make(type));

  @override
  Future<bool> authorize(AuthProvider provider) => showProviderSheet(provider);

  @override
  void showError(String message) => AppNavigator.showAppMessage(AppMessageFactory.error(message));

  @override
  void showInfo(String message) => AppNavigator.showAppMessage(AppMessageFactory.success(message));
}
