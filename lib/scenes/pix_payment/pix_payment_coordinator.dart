import 'package:core/core.dart';
import 'package:design_system/design_system.dart';

import '../../app/app_navigator.dart';
import '../../app/session_expired.dart';
import '../payment_result/payment_result_factory.dart';

abstract interface class PixPaymentCoordinator {
  /// Resultado em tela inteira (aprovado, recusado ou expirado); devolve o destino escolhido.
  Future<String?> showResult(Order order);

  /// "Escolher outra forma de pagamento? O Pix atual será cancelado."
  Future<bool> confirmGiveUp();

  /// Sai da tela do Pix devolvendo o destino (`PaymentDestination`) à tela do pedido; `null` =
  /// saiu com o Pix ainda valendo (ele continua: "Ver Pix" no pedido e no painel).
  void exit(String? destination);

  void showMessage(AppMessageViewModel message);

  void sessionExpired();
}

class DefaultPixPaymentCoordinator implements PixPaymentCoordinator {
  @override
  Future<String?> showResult(Order order) =>
      AppNavigator.push<String>(PaymentResultSceneFactory.make(order), silent: true);

  @override
  Future<bool> confirmGiveUp() => AppNavigator.confirm(
        title: 'Escolher outra forma de pagamento?',
        message: 'O Pix atual será cancelado.',
        confirmLabel: 'Escolher outra forma',
      );

  @override
  void exit(String? destination) => AppNavigator.pop<String>(destination);

  @override
  void showMessage(AppMessageViewModel message) => AppNavigator.showAppMessage(message);

  @override
  void sessionExpired() => goToLoginAfterSessionExpired();
}
