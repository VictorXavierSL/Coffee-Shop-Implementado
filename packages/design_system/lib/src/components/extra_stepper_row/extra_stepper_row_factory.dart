import 'package:flutter/widgets.dart';

import '../quantity_stepper/quantity_stepper_view_model.dart';
import 'extra_stepper_row_view_model.dart';

abstract final class ExtraStepperRowFactory {
  /// Adicional com quantidade de 0 até [max]. Indisponível → sem "+" e com a etiqueta "Esgotado".
  static ExtraStepperRowViewModel make({
    required String name,
    required String priceLabel,
    required int quantity,
    required int max,
    bool isAvailable = true,
    VoidCallback? onIncrement,
    VoidCallback? onDecrement,
  }) {
    return ExtraStepperRowViewModel(
      name: name,
      priceLabel: priceLabel,
      isAvailable: isAvailable,
      stepper: QuantityStepperViewModel(
        value: quantity,
        min: 0,
        max: max,
        onIncrement: isAvailable ? onIncrement : null,
        onDecrement: onDecrement,
      ),
    );
  }
}
