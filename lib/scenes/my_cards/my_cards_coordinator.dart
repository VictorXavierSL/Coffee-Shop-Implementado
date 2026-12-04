import 'package:core/core.dart';
import 'package:design_system/design_system.dart';

import '../../app/app_navigator.dart';
import '../../app/session_expired.dart';
import '../card_form/card_form_factory.dart';

abstract interface class MyCardsCoordinator {
  /// Cadastro da 011-A. Devolve o cartão salvo, se salvou.
  Future<SavedCard?> addCard();
  Future<bool> confirmRemove(String cardLabel);
  void close();
  void showMessage(AppMessageViewModel message);
  void sessionExpired();
}

class DefaultMyCardsCoordinator implements MyCardsCoordinator {
  @override
  Future<SavedCard?> addCard() => AppNavigator.push<SavedCard>(CardFormFactory.make());

  @override
  Future<bool> confirmRemove(String cardLabel) => AppNavigator.confirm(
        title: 'Remover o cartão $cardLabel?',
        message: 'Ele deixa de aparecer no pagamento. Pedidos antigos não mudam.',
        confirmLabel: 'Remover',
        cancelLabel: 'Manter',
      );

  @override
  void close() => AppNavigator.pop<void>();

  @override
  void showMessage(AppMessageViewModel message) => AppNavigator.showAppMessage(message);

  @override
  void sessionExpired() => goToLoginAfterSessionExpired();
}
