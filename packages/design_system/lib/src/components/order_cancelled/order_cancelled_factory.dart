import 'package:flutter/widgets.dart';

import '../action_button/action_button_factory.dart';
import 'order_cancelled_view_model.dart';

abstract final class OrderCancelledFactory {
  static const message = 'Pedido cancelado com sucesso.';

  static OrderCancelledViewModel make({required VoidCallback onViewOrder, required VoidCallback onBackToMenu}) =>
      OrderCancelledViewModel(
        message: message,
        primary: ActionButtonFactory.primary(label: 'Ver pedido', onPressed: onViewOrder),
        secondary: ActionButtonFactory.secondary(label: 'Voltar ao cardápio', onPressed: onBackToMenu),
      );
}
