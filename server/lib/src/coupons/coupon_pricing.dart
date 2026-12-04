import '../orders/pricing.dart';

/// Código digitado: aparado, sem espaços, em maiúsculas (022 research R4).
abstract final class CouponCode {
  static final _format = RegExp(r'^[A-Z0-9]{4,20}$');
  static final _spaces = RegExp(r'\s+');

  /// `" cafe10 "` → `CAFE10`; fora do formato → `null`.
  static String? normalize(Object? raw) {
    if (raw is! String || raw.length > 40) return null;
    final code = raw.replaceAll(_spaces, '').toUpperCase();
    return _format.hasMatch(code) ? code : null;
  }
}

/// Desconto do cupom em centavos (022 research R3): só sobre os produtos participantes, nunca
/// sobre a taxa de entrega, e o total nunca abaixo de R$ 1,00.
abstract final class CouponPricing {
  static const minTotalCents = 100;

  /// Soma das linhas participantes (`participants` vazio = todas).
  /// 025: [sizes] restringe por tamanho (`S`, `M`, `L`; vazio = todos); os tipos (categorias) já
  /// vêm resolvidos em [participants]. Um item participa se atende a cada grupo marcado.
  static int base(List<PricedLine> lines, Set<String> participants, [Set<String> sizes = const {}]) => lines
      .where((l) => participants.isEmpty || participants.contains(l.productId))
      .where((l) => sizes.isEmpty || sizes.contains(l.size))
      .fold(0, (sum, l) => sum + l.totalCents);

  static int discount({
    required String kind,
    required int valueCents,
    required int baseCents,
    required int subtotalCents,
    required int feeCents,
  }) {
    var d = kind == 'percent' ? ((baseCents * valueCents) / 10000).round() : valueCents;
    if (d > baseCents) d = baseCents;
    final total = subtotalCents + feeCents - d;
    if (total < minTotalCents) d -= minTotalCents - total;
    return d < 0 ? 0 : d;
  }
}
