import 'package:core/core.dart';

/// Textos comuns das telas do Painel de ADM (024).
abstract final class AdminFormat {
  static String _two(int v) => v.toString().padLeft(2, '0');

  /// "14:30", na hora do aparelho.
  static String hhmm(DateTime d) {
    final l = d.toLocal();
    return '${_two(l.hour)}:${_two(l.minute)}';
  }

  /// "04/12 14:30".
  static String dateTime(DateTime d) {
    final l = d.toLocal();
    return '${_two(l.day)}/${_two(l.month)} ${hhmm(l)}';
  }

  /// "Pedido 1003" a partir de `ord_1003`.
  static String orderNumber(String id) => id.replaceFirst('ord_', '');

  static String status(OrderStatus s) => switch (s) {
        OrderStatus.placed => 'Recebido',
        OrderStatus.preparing => 'Em preparo',
        OrderStatus.awaitingCourier => 'Esperando o entregador',
        OrderStatus.onTheWay => 'A caminho',
        OrderStatus.atDoor => 'Na porta',
        OrderStatus.delivered => 'Entregue',
        OrderStatus.completed => 'Concluído',
        OrderStatus.readyForPickup => 'Pronto para retirar',
        OrderStatus.pickedUp => 'Retirado',
        OrderStatus.cancelled => 'Cancelado',
        OrderStatus.awaitingPayment => 'Aguardando pagamento',
        OrderStatus.notPaid => 'Não pago',
      };

  /// Etapas do histórico do detalhe (`timeline`).
  static String step(String step) => switch (step) {
        'placed' => 'Pedido feito',
        'on_the_way' => 'Saiu para entrega',
        'at_door' => 'Na porta',
        'courier_marked' => 'Marcação do entregador',
        'customer_confirmed' => 'Cliente confirmou',
        'closed' => 'Encerrado',
        'cancelled' => 'Cancelado',
        _ => step,
      };

  static String courierMark(String mark) => switch (mark) {
        'delivered' => 'Cliente recebeu',
        'absent' => 'Cliente ausente',
        'refused' => 'Recusado',
        _ => mark,
      };

  /// Tipos do filtro do registro (`auditTypes`).
  static String auditType(String type) => switch (type) {
        'demo' => 'Demonstração',
        'product' => 'Cardápio',
        'promotion' => 'Promoções',
        'coupon' => 'Cupons',
        'fee' => 'Taxas',
        'review' => 'Revisões',
        'user' => 'Usuários',
        'rating' => 'Avaliações',
        'courier' => 'Entregadores',
        _ => type,
      };

  /// Rótulo de uma ação do registro (`demo.advance`...). Ação sem rótulo aparece como veio.
  static String action(String action) => switch (action) {
        'demo.advance' => 'Avançou a etapa do pedido',
        'demo.pix_settle' => 'Respondeu o Pix do pedido',
        'demo.pix_expiring' => 'Avisou Pix a vencer',
        'demo.courier' => 'Marcou pelo entregador',
        'demo.review' => 'Decidiu a análise do pedido',
        'demo.cancellation_settle' => 'Confirmou o estorno do cancelamento',
        'demo.deliveries_sweep' => 'Varreu as entregas',
        'demo.legal_publish' => 'Publicou nova versão dos termos',
        'demo.reset' => 'Restaurou os dados de demonstração',
        'demo.interscreens' => 'Forçou uma inter tela para todos',
        // 026 e 030 T007.
        'user.password_reset' => 'Enviou a recuperação de senha',
        'user.unlock' => 'Desbloqueou as tentativas',
        'user.suspend' => 'Suspendeu a conta',
        'user.reactivate' => 'Reativou a conta',
        'user.review' => 'Colocou em análise',
        'user.review_end' => 'Encerrou a análise',
        'user.role' => 'Mudou o papel',
        'rating.block' => 'Bloqueou uma avaliação',
        'rating.unblock' => 'Desbloqueou uma avaliação',
        'rating.feature' => 'Destacou uma avaliação',
        'rating.delete' => 'Excluiu uma avaliação',
        _ => action,
      };
}
