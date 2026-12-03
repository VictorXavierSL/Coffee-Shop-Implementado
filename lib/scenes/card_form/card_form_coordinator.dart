import 'package:core/core.dart';
import 'package:design_system/design_system.dart';

import '../../app/app_navigator.dart';
import '../../app/session_expired.dart';

abstract interface class CardFormCoordinator {
  /// Volta ao pagamento com o cartão novo já escolhido.
  void saved(SavedCard card);
  void close();

  /// "Descartar o cadastro do cartão?" (011-A edge case).
  Future<bool> confirmDiscard();
  void showMessage(AppMessageViewModel message);
  void sessionExpired();
}

class DefaultCardFormCoordinator implements CardFormCoordinator {
  @override
  void saved(SavedCard card) => AppNavigator.pop<SavedCard>(card);

  @override
  void close() => AppNavigator.pop<SavedCard>();

  @override
  Future<bool> confirmDiscard() => AppNavigator.confirm(
        title: 'Descartar o cadastro do cartão?',
        message: 'Os dados digitados serão apagados.',
        confirmLabel: 'Descartar',
        cancelLabel: 'Continuar editando',
      );

  @override
  void showMessage(AppMessageViewModel message) => AppNavigator.showAppMessage(message);

  @override
  void sessionExpired() => goToLoginAfterSessionExpired();
}
