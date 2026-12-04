import 'package:flutter/material.dart';

import 'notification_tile_view_model.dart';

abstract final class NotificationTileFactory {
  /// Ícone de cada tipo do contrato (020); tipo desconhecido usa o sino.
  static IconData iconFor(String type) => switch (type) {
        'order_confirmed' => Icons.check_circle_outline_rounded,
        'ready_for_pickup' => Icons.storefront_outlined,
        'out_for_delivery' => Icons.delivery_dining_outlined,
        'at_door' => Icons.door_front_door_outlined,
        'delivered' => Icons.local_cafe_outlined,
        'payment_refunded' || 'refund_available' || 'refund_completed' => Icons.currency_exchange_rounded,
        'order_cancelled' || 'delivery_cancelled' => Icons.cancel_outlined,
        'courier_absent_retry' => Icons.person_search_outlined,
        'pix_expiring' => Icons.timer_outlined,
        'invoice_issued' => Icons.receipt_long_outlined,
        'rate_order' => Icons.star_outline_rounded,
        'chat_message' => Icons.chat_bubble_outline_rounded,
        _ => Icons.notifications_none_rounded,
      };

  static NotificationTileViewModel make({
    required String type,
    required String title,
    required String body,
    required String timeLabel,
    bool unread = false,
    VoidCallback? onTap,
  }) =>
      NotificationTileViewModel(
        icon: iconFor(type),
        title: title,
        body: body,
        timeLabel: timeLabel,
        unread: unread,
        onTap: onTap,
      );
}
