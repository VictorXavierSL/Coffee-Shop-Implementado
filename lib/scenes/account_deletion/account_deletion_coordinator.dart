import 'package:design_system/design_system.dart';

import '../../app/app_navigator.dart';
import '../../app/session_expired.dart';
import '../login/login_factory.dart';

abstract interface class AccountDeletionCoordinator {
  Future<bool> confirmFinal();
  void deleted();
  void close();
  void showMessage(AppMessageViewModel message);
  void sessionExpired();
}

class DefaultAccountDeletionCoordinator implements AccountDeletionCoordinator {
  @override
  Future<bool> confirmFinal() => AppNavigator.confirm(
        title: 'Excluir a conta de vez?',
        message: 'Isso não pode ser desfeito.',
        confirmLabel: 'Excluir',
        cancelLabel: 'Manter conta',
      );

  @override
  void deleted() {
    AppNavigator.showAppMessage(AppMessageFactory.info('Sua conta foi excluída.'));
    AppNavigator.resetTo(LoginFactory.make());
  }

  @override
  void close() => AppNavigator.pop<void>();

  @override
  void showMessage(AppMessageViewModel message) => AppNavigator.showAppMessage(message);

  @override
  void sessionExpired() => goToLoginAfterSessionExpired();
}
