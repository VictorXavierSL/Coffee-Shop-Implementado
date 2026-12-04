import 'package:flutter/widgets.dart';

import '../text_field/app_text_field_factory.dart';
import '../text_field/app_text_field_view_model.dart';
import 'price_cost_row_view_model.dart';

abstract final class PriceCostRowFactory {
  static const lossText = 'Este tamanho dá prejuízo.';

  /// [price] e [cost] em texto ("12,90"); a margem e o aviso são calculados aqui quando os dois
  /// valores são números válidos.
  static PriceCostRowViewModel make({
    required String title,
    required String price,
    required String cost,
    String? priceError,
    String? costError,
    ValueChanged<String>? onPriceChanged,
    ValueChanged<String>? onCostChanged,
    bool included = true,
    ValueChanged<bool>? onIncludedChanged,
    AppTextFieldViewModel? extraField,
    bool enabled = true,
    String lossWarning = lossText,
  }) {
    final p = parse(price);
    final c = parse(cost);
    final margin = (p != null && c != null) ? p - c : null;
    return PriceCostRowViewModel(
      title: title,
      price: AppTextFieldFactory.money(
          label: 'Preço', hint: '0,00', initialValue: price, errorText: priceError, isEnabled: enabled && included, onChanged: onPriceChanged),
      cost: AppTextFieldFactory.money(
          label: 'Custo', hint: '0,00', initialValue: cost, errorText: costError, isEnabled: enabled && included, onChanged: onCostChanged),
      marginLabel: margin == null || !included ? null : 'Margem: ${money(margin)}',
      lossWarning: margin != null && margin < 0 && included ? lossWarning : null,
      included: included,
      onIncludedChanged: onIncludedChanged,
      extraField: extraField,
    );
  }

  /// "12,90" ou "12.90" → 12.9; vazio ou inválido → `null`.
  static double? parse(String text) {
    final t = text.trim().replaceAll(',', '.');
    if (t.isEmpty || '.'.allMatches(t).length > 1) return null;
    return double.tryParse(t);
  }

  /// R$ com vírgula; negativo com o sinal antes ("-R$ 1,20").
  static String money(double v) {
    final cents = (v.abs() * 100).round();
    final reais = cents ~/ 100;
    final rest = (cents % 100).toString().padLeft(2, '0');
    return '${v < 0 ? '-' : ''}R\$ $reais,$rest';
  }
}
