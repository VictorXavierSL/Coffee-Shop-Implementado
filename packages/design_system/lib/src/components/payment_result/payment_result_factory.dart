import 'package:flutter/widgets.dart';

import 'payment_result_view_model.dart';

/// Destinos dos botões do resultado (a cena navega a partir deles).
abstract final class PaymentDestination {
  static const tracking = 'tracking';
  static const menu = 'menu';
  static const otherPayment = 'other_payment';
  static const cart = 'cart';

  /// "Gerar novo Pix" (015 US2).
  static const renewPix = 'renew_pix';
}

abstract final class PaymentResultFactory {
  static PaymentResultViewModel approved({required ValueChanged<String> onExitTo}) => PaymentResultViewModel(
        outcome: PaymentOutcome.approved,
        title: 'Compra concluída!',
        message: 'Seu pagamento foi confirmado e o pedido já está sendo preparado.',
        primary: const PaymentResultAction(label: 'Acompanhar pedido', destination: PaymentDestination.tracking),
        secondary: const PaymentResultAction(label: 'Voltar ao cardápio', destination: PaymentDestination.menu),
        onExitTo: onExitTo,
      );

  static PaymentResultViewModel declined({
    required ValueChanged<String> onExitTo,
    String message = 'O pagamento foi recusado. Tente outra forma de pagamento.',
  }) =>
      PaymentResultViewModel(
        outcome: PaymentOutcome.declined,
        title: 'Não foi possível realizar a transação',
        message: message,
        primary: const PaymentResultAction(label: 'Tentar outra forma', destination: PaymentDestination.otherPayment),
        secondary: const PaymentResultAction(label: 'Voltar ao cardápio', destination: PaymentDestination.menu),
        onExitTo: onExitTo,
      );

  static PaymentResultViewModel refunded({required ValueChanged<String> onExitTo}) => PaymentResultViewModel(
        outcome: PaymentOutcome.refunded,
        title: 'Não foi possível concluir o pedido. O valor foi estornado.',
        message: 'Nada foi cobrado. Seu carrinho continua salvo.',
        primary: const PaymentResultAction(label: 'Voltar ao carrinho', destination: PaymentDestination.cart),
        secondary: const PaymentResultAction(label: 'Voltar ao cardápio', destination: PaymentDestination.menu),
        onExitTo: onExitTo,
      );

  /// Pix vencido (015 US2): fumaça do recusado, nada cobrado, "Gerar novo Pix" ou o carrinho.
  static PaymentResultViewModel pixExpired({required ValueChanged<String> onExitTo}) => PaymentResultViewModel(
        outcome: PaymentOutcome.declined,
        title: 'O Pix expirou',
        message: 'O Pix expirou. Nenhum valor foi cobrado.',
        primary: const PaymentResultAction(label: 'Gerar novo Pix', destination: PaymentDestination.renewPix),
        secondary: const PaymentResultAction(label: 'Voltar ao carrinho', destination: PaymentDestination.cart),
        onExitTo: onExitTo,
      );
}
