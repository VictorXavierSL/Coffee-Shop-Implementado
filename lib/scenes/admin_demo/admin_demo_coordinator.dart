import 'package:design_system/design_system.dart';

import '../../app/app_navigator.dart';
import '../../app/session_expired.dart';
import '../login/login_factory.dart';

abstract interface class AdminDemoCoordinator {
  void close();
  void showMessage(AppMessageViewModel message);
  Future<bool> confirmReset();

  /// Depois de restaurar os dados: a sessão acabou, volta ao login.
  void afterReset();
  void accessDenied();
  void sessionExpired();
}

class DefaultAdminDemoCoordinator implements AdminDemoCoordinator {
  @override
  void close() => AppNavigator.pop<void>();

  @override
  void showMessage(AppMessageViewModel message) => AppNavigator.showAppMessage(message);

  @override
  Future<bool> confirmReset() => AppNavigator.confirm(
        title: 'Restaurar os dados?',
        message: 'Pedidos, contas e ações de demonstração voltam ao início. Você sai do painel.',
        confirmLabel: 'Restaurar',
      );

  @override
  void afterReset() => AppNavigator.resetTo(LoginFactory.make());

  @override
  void accessDenied() => goToLoginAfterAccessDenied();

  @override
  void sessionExpired() => goToLoginAfterSessionExpired();
}
