import 'package:core/core.dart';

/// O resultado já veio na resposta do `POST /orders` (007): esta cena não chama a API.
abstract interface class PaymentResultServer {
  Order get order;
}

class DefaultPaymentResultServer implements PaymentResultServer {
  const DefaultPaymentResultServer(this.order);

  @override
  final Order order;
}
