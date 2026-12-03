import 'package:flutter/widgets.dart';

import '../quantity_stepper/quantity_stepper_view_model.dart';

/// Linha de um adicional nos detalhes do café (023): nome, preço por unidade e quantidade.
@immutable
class ExtraStepperRowViewModel {
  const ExtraStepperRowViewModel({
    required this.name,
    required this.priceLabel,
    required this.stepper,
    this.isAvailable = true,
  });

  final String name;

  /// Ex.: "+ R$ 3,00" (o app formata).
  final String priceLabel;
  final QuantityStepperViewModel stepper;
  final bool isAvailable;

  /// "Máximo 2" aparece quando o "+" para no limite.
  bool get atLimit => stepper.value >= stepper.max;
  String get limitHint => 'Máximo ${stepper.max}';
}
