import 'package:core/core.dart';
import 'package:design_system/design_system.dart';

import '../../scenes/order_detail/order_detail_factory.dart';
import '../../scenes/order_rating/order_rating_factory.dart';
import '../../scenes/pix_payment/pix_payment_factory.dart';
import '../app_navigator.dart';

/// Abre o assunto de uma notificação (020 SC-002: da lista ou do aviso, um toque).
abstract final class NotificationDestinations {
  static const chatLater = 'O chat com o entregador chega numa próxima versão.';

  static Future<void> open(AppNotification n) async {
    final id = n.orderId;
    if (id == null) return;
    switch (n.screen) {
      case NotificationScreen.pix:
        await AppNavigator.push<void>(PixPaymentFactory.make(id));
      case NotificationScreen.orderRating:
        await AppNavigator.push<void>(OrderRatingFactory.make(id));
      case NotificationScreen.chat:
        AppNavigator.showAppMessage(AppMessageFactory.info(chatLater)); // 029, onda 7
      case NotificationScreen.orderDetail || NotificationScreen.unknown:
        await AppNavigator.push<void>(OrderDetailFactory.make(id));
    }
  }
}
