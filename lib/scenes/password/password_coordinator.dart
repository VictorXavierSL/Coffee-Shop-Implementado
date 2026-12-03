import 'package:core/core.dart';
import 'package:design_system/design_system.dart';

import '../../app/app_navigator.dart';
import '../../app/post_login_router.dart';
import '../login/login_factory.dart';
import '../login/provider_sheet.dart';
import '../password_recovery/password_recovery_factory.dart';

abstract interface class PasswordCoordinator {
  void signedIn(User user);
  Future<String?> openRecovery(String identifier);
  Future<bool> authorize(AuthProvider provider);
  void useAnotherAccount();
  void showInfo(String message);
}

class DefaultPasswordCoordinator implements PasswordCoordinator {
  DefaultPasswordCoordinator({required this.overlay});

  /// Por cima da tela em uso (sessão expirada, 005 US5): ao entrar, fecha com `true`.
  final bool overlay;

  @override
  void signedIn(User user) => overlay ? AppNavigator.pop<bool>(true) : PostLoginRouter.continueWith(user);

  @override
  Future<String?> openRecovery(String identifier) =>
      AppNavigator.push<String>(PasswordRecoveryFactory.make(identifier: identifier));

  @override
  Future<bool> authorize(AuthProvider provider) => showProviderSheet(provider);

  @override
  void useAnotherAccount() => AppNavigator.resetTo(LoginFactory.make());

  @override
  void showInfo(String message) => AppNavigator.showAppMessage(AppMessageFactory.success(message));
}
