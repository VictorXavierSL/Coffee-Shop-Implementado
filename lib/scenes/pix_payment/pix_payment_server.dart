import 'package:core/core.dart';
import 'package:flutter/services.dart';

/// Dados da tela do Pix (015): a cobrança, o pedido (para o resultado) e a área de transferência.
abstract interface class PixPaymentServer {
  /// `GET /orders/{id}/pix` — só lê.
  Future<PixCharge> pix(String orderId);

  /// `POST /orders/{id}/pix/renew` — "Gerar novo Pix".
  Future<PixCharge> renew(String orderId);

  /// `POST /orders/{id}/pix/cancel` — desistir do Pix.
  Future<PixCharge> cancel(String orderId);

  /// `POST /demo/orders/{id}/pix/settle` — **Simulado**: "Simular pagamento agora".
  Future<PixCharge> settleDemo(String orderId);

  /// `GET /orders/{id}` — o pedido com o resultado, para a tela de resultado.
  Future<Order> order(String orderId);

  /// Copia [text] para a área de transferência; `false` se o aparelho não deixar.
  Future<bool> copy(String text);
}

class DefaultPixPaymentServer implements PixPaymentServer {
  DefaultPixPaymentServer({required OrderRepository orderRepository}) : _orders = orderRepository;

  final OrderRepository _orders;

  @override
  Future<PixCharge> pix(String orderId) => _orders.pix(orderId);

  @override
  Future<PixCharge> renew(String orderId) => _orders.renewPix(orderId);

  @override
  Future<PixCharge> cancel(String orderId) => _orders.cancelPix(orderId);

  @override
  Future<PixCharge> settleDemo(String orderId) => _orders.settlePixDemo(orderId);

  @override
  Future<Order> order(String orderId) => _orders.order(orderId);

  @override
  Future<bool> copy(String text) async {
    try {
      await Clipboard.setData(ClipboardData(text: text));
      return true;
    } catch (_) {
      return false;
    }
  }
}
