import 'package:core/core.dart';

import '../../scenes/order_chat/order_chat_factory.dart';
import '../../scenes/order_detail/order_detail_factory.dart';
import '../../scenes/order_rating/order_rating_factory.dart';
import '../../scenes/pix_payment/pix_payment_factory.dart';
import '../app_navigator.dart';

/// Abre o assunto de uma notificação (020 SC-002: da lista ou do aviso, um toque).
abstract final class NotificationDestinations {
  /// [asCourier]: a conta logada é o entregador (o painel dele também recebe o aviso do chat).
  static bool asCourier = false;

  static Future<void> open(AppNotification n) async {
    final id = n.orderId;
    if (id == null) return;
    switch (n.screen) {
      case NotificationScreen.pix:
        await AppNavigator.push<void>(PixPaymentFactory.make(id));
      case NotificationScreen.orderRating:
        await AppNavigator.push<void>(OrderRatingFactory.make(id));
      case NotificationScreen.chat:
        // 029: o entregador abre pelas rotas dele; o cliente, pelas do pedido.
        await AppNavigator.push<void>(OrderChatFactory.make(id, asCourier: asCourier));
      case NotificationScreen.orderDetail || NotificationScreen.unknown:
        await AppNavigator.push<void>(OrderDetailFactory.make(id));
    }
  }
}
