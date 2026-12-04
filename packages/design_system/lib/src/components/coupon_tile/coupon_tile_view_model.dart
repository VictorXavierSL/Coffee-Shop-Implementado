import 'package:flutter/widgets.dart';

/// Um cupom em "Meus cupons" (022-B): código, regra, validade, "Vence hoje" e "Usar".
@immutable
class CouponTileViewModel {
  const CouponTileViewModel({
    required this.code,
    required this.rule,
    required this.dateLabel,
    this.badge,
    this.dimmed = false,
    this.isLoading = false,
    this.onUse,
  });

  final String code;
  final String rule;

  /// "Válido até 31/12", "Usado em 03/12 · Pedido 1003", "Venceu em 01/12".
  final String dateLabel;

  /// "Vence hoje" (destaque) ou `null`.
  final String? badge;

  /// Usados e vencidos: esmaecido e sem "Usar".
  final bool dimmed;
  final bool isLoading;
  final VoidCallback? onUse;
}
