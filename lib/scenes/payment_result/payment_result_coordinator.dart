import '../../app/app_navigator.dart';

abstract interface class PaymentResultCoordinator {
  /// Sai do resultado devolvendo o destino escolhido (`PaymentDestination`) à tela do pedido.
  void exit(String destination);
}

class DefaultPaymentResultCoordinator implements PaymentResultCoordinator {
  @override
  void exit(String destination) => AppNavigator.pop<String>(destination);
}
