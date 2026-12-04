import 'package:flutter/widgets.dart';

import '../../app/app_dependencies.dart';
import 'order_chat_coordinator.dart';
import 'order_chat_server.dart';
import 'order_chat_view.dart';
import 'order_chat_view_model.dart';

abstract final class OrderChatFactory {
  /// [asCourier]: o entregador da vez (rotas `/courier/...`); senão, o cliente do pedido.
  static Widget make(String orderId, {bool asCourier = false}) {
    final deps = AppDependencies.instance;
    return OrderChatView(
      viewModel: OrderChatViewModel(
        orderId: orderId,
        asCourier: asCourier,
        server: DefaultOrderChatServer(chat: deps.chatRepository, asCourier: asCourier),
        coordinator: DefaultOrderChatCoordinator(),
        newId: deps.pendingMarks.newId,
      ),
    );
  }
}
