import 'package:flutter/foundation.dart';

import '../action_button/action_button_view_model.dart';

/// Tela inteira do cancelamento (017 R7): a xícara triste, a mensagem e dois botões.
@immutable
class OrderCancelledViewModel {
  const OrderCancelledViewModel({
    required this.message,
    required this.primary,
    required this.secondary,
  });

  final String message;

  /// "Ver pedido".
  final ActionButtonViewModel primary;

  /// "Voltar ao cardápio".
  final ActionButtonViewModel secondary;
}
