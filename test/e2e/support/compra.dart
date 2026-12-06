import 'package:core/core.dart';

import 'servidor.dart';

/// Endereço de entrega dos pedidos dos fluxos (Palmas-TO).
const enderecoDemo = Address(title: 'Casa', line: 'Quadra 104 Norte, Palmas-TO');

/// Tira tudo do carrinho e o cupom, para o fluxo começar limpo.
Future<void> esvaziar(Aparelho a) async {
  var cart = await a.cart.get();
  for (final l in cart.lines) {
    cart = await a.cart.remove(l.lineId);
  }
  if (cart.summary.coupon != null) await a.coupons.remove();
}

/// Carrinho só com [produto] e o pedido no cartão salvo [cartaoId].
Future<Order> comprarNoCartao(Aparelho a, String produto, String cartaoId, {int quantidade = 1}) async {
  await esvaziar(a);
  await a.cart.add(produto, quantity: quantidade);
  return a.orders.checkout(
    deliveryType: DeliveryType.deliver,
    paymentMethod: PaymentMethod.credit,
    idempotencyKey: OrderRepository.newIdempotencyKey(),
    address: enderecoDemo,
    savedCardId: cartaoId,
    cvv: '123',
  );
}

/// Carrinho só com [produto] e o pedido no Pix (fica esperando o pagamento).
Future<Order> comprarNoPix(Aparelho a, String produto) async {
  await esvaziar(a);
  await a.cart.add(produto);
  return a.orders.checkout(
    deliveryType: DeliveryType.deliver,
    paymentMethod: PaymentMethod.pix,
    idempotencyKey: OrderRepository.newIdempotencyKey(),
    address: enderecoDemo,
  );
}

/// Um pedido pago e confirmado da Ana (Caffe Mocha no cartão salvo).
Future<Order> pedidoPago(Aparelho a) async {
  final cartao = (await a.cards.list()).first;
  return comprarNoCartao(a, 'p_caffe_mocha', cartao.id);
}

/// Consulta até a condição valer ou o limite passar; devolve o último valor.
Future<T> esperar<T>(Future<T> Function() ler, bool Function(T) pronto,
    {Duration limite = const Duration(seconds: 15), Duration intervalo = const Duration(milliseconds: 500)}) async {
  final fim = DateTime.now().add(limite);
  var valor = await ler();
  while (!pronto(valor) && DateTime.now().isBefore(fim)) {
    await Future<void>.delayed(intervalo);
    valor = await ler();
  }
  return valor;
}
