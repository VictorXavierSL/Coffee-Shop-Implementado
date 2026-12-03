/// Preço do pedido em centavos (002 data-model: Regras de negócio da base — Preço).
class PricedLine {
  PricedLine({
    required this.productId,
    required this.name,
    required this.size,
    required this.quantity,
    required this.unitCents,
    this.customization,
    this.customizationSummary,
    this.extraCents = 0,
  });
  final String productId;
  final String name;
  final String size;
  final int quantity;
  final int unitCents;

  /// Personalização canônica e resumo (023), gravados no pedido para a onda 5.
  final Map<String, Object?>? customization;
  final String? customizationSummary;

  /// Leite e adicionais por unidade, já somados em [unitCents].
  final int extraCents;

  int get totalCents => unitCents * quantity;
}

class PriceSummary {
  PriceSummary({
    required this.subtotalCents,
    required this.feeOriginalCents,
    required this.feeCents,
    this.couponCode,
    this.couponCents = 0,
  });

  final int subtotalCents;
  final int feeOriginalCents;
  final int feeCents;

  /// Cupom aplicado (022-A): só sobre os produtos; a taxa de entrega nunca é descontada.
  final String? couponCode;
  final int couponCents;

  PriceSummary withCoupon(String code, int cents) => PriceSummary(
        subtotalCents: subtotalCents,
        feeOriginalCents: feeOriginalCents,
        feeCents: feeCents,
        couponCode: code,
        couponCents: cents,
      );

  Map<String, Object?>? get couponJson =>
      couponCode == null ? null : {'code': couponCode, 'amount': couponCents / 100, 'label': 'Desconto ($couponCode)'};

  int get discountCents => feeOriginalCents - feeCents;
  int get totalCents => subtotalCents + feeCents - couponCents;
  String? get discountLabel => discountCents > 0 ? '1 desconto aplicado' : null;

  /// Retirada: taxas zeradas e sem rótulo.
  factory PriceSummary.of(List<PricedLine> lines, {required bool delivery, required int feeOriginalCents, required int feeCents}) =>
      PriceSummary(
        subtotalCents: lines.fold(0, (sum, l) => sum + l.totalCents),
        feeOriginalCents: delivery ? feeOriginalCents : 0,
        feeCents: delivery ? feeCents : 0,
      );

  Map<String, Object?> toJson() => {
        'subtotal': subtotalCents / 100,
        'deliveryFeeOriginal': feeOriginalCents / 100,
        'deliveryFee': feeCents / 100,
        'discount': discountCents / 100,
        'discountLabel': discountLabel,
        'total': totalCents / 100,
        if (couponCode != null) 'coupon': couponJson,
      };
}

/// "7.00" ou 7 → 700 (texto das `settings` ou número do banco).
int parseCents(Object? value) {
  if (value is int) return value * 100;
  if (value is num) return (value * 100).round();
  final text = value.toString().trim();
  final parts = text.split('.');
  final whole = int.parse(parts[0]);
  final frac = parts.length > 1 ? int.parse(parts[1].padRight(2, '0').substring(0, 2)) : 0;
  return whole * 100 + (whole < 0 ? -frac : frac);
}
