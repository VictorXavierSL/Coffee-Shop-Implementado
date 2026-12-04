/// Valor do reembolso no cancelamento (017 FR-006; primeiro uso na 016, pelo recusado).
///
/// Base: o valor **pago** pelos produtos (subtotal − cupom, 016 A-1). A taxa de entrega nunca
/// volta, salvo no "devolver tudo" da análise (`full`).
abstract final class RefundPolicy {
  /// Etapas em que o preparo ainda não começou (devolve 100% dos produtos).
  static const beforePreparing = {'placed'};

  static ({int amountCents, int retainedDeliveryCents, int retainedCancellationCents}) compute({
    required int paidProductsCents,
    required int deliveryFeeCents,
    required String stage,
    required num cancellationFeePercent,
    bool full = false,
  }) {
    if (full) return (amountCents: paidProductsCents + deliveryFeeCents, retainedDeliveryCents: 0, retainedCancellationCents: 0);
    final fee = beforePreparing.contains(stage) ? 0 : (paidProductsCents * cancellationFeePercent / 100).round();
    return (
      amountCents: paidProductsCents - fee,
      retainedDeliveryCents: deliveryFeeCents,
      retainedCancellationCents: fee,
    );
  }
}
