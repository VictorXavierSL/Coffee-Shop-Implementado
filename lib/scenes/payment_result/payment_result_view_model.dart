import 'package:core/core.dart';
import 'package:design_system/design_system.dart' as ds;

import 'payment_result_coordinator.dart';
import 'payment_result_server.dart';

/// Resultado do pagamento em tela inteira (003 US3, 007 US1): aprovado, recusado ou estornado.
/// Não avança sozinho; cada botão devolve um destino à tela do pedido.
class PaymentResultViewModel {
  PaymentResultViewModel({required PaymentResultServer server, required PaymentResultCoordinator coordinator})
      : _server = server,
        _coordinator = coordinator;

  final PaymentResultServer _server;
  final PaymentResultCoordinator _coordinator;

  Order get order => _server.order;

  PaymentStatus get status => order.payment?.status ?? PaymentStatus.approved;

  void exitTo(String destination) => _coordinator.exit(destination);

  ds.PaymentResultViewModel get result => switch (status) {
        PaymentStatus.approved || PaymentStatus.pending => ds.PaymentResultFactory.approved(onExitTo: exitTo),
        PaymentStatus.refunded => ds.PaymentResultFactory.refunded(onExitTo: exitTo),
        PaymentStatus.declined => ds.PaymentResultFactory.declined(
            onExitTo: exitTo,
            message: order.payment?.reason ?? 'O pagamento foi recusado. Tente outra forma de pagamento.',
          ),
        // 015 US2: Pix vencido → "Gerar novo Pix" ou o carrinho.
        PaymentStatus.expired => ds.PaymentResultFactory.pixExpired(onExitTo: exitTo),
        PaymentStatus.cancelled => ds.PaymentResultFactory.declined(
            onExitTo: exitTo,
            message: order.payment?.reason ?? 'Pix cancelado. Nenhum valor foi cobrado.',
          ),
      };
}
