import 'package:flutter/widgets.dart';

import '../text_field/app_text_field_view_model.dart';

/// Preço e custo de um tamanho (ou de um adicional) no formulário do cardápio (025 US1). O custo
/// pode passar do preço: é permitido, com o aviso "Este tamanho dá prejuízo.".
@immutable
class PriceCostRowViewModel {
  const PriceCostRowViewModel({
    required this.title,
    required this.price,
    required this.cost,
    this.marginLabel,
    this.lossWarning,
    this.included = true,
    this.onIncludedChanged,
    this.extraField,
  });

  /// "G · 350 ml" ou o nome do adicional.
  final String title;
  final AppTextFieldViewModel price;
  final AppTextFieldViewModel cost;

  /// "Margem: R$ 5,40" (ou `null` quando os valores ainda não são válidos).
  final String? marginLabel;
  final String? lossWarning;

  /// O produto vende este tamanho. Com [onIncludedChanged] nulo, o interruptor não aparece.
  final bool included;
  final ValueChanged<bool>? onIncludedChanged;

  /// Terceiro campo opcional, ao lado (ml do tamanho ou limite do adicional).
  final AppTextFieldViewModel? extraField;
}
