import 'package:flutter/widgets.dart';

import 'order_history_tile_view_model.dart';

abstract final class OrderHistoryTileFactory {
  static OrderHistoryTileViewModel make({
    required String number,
    required String dateLabel,
    required String itemsLabel,
    required String totalLabel,
    required String statusLabel,
    OrderStatusTone tone = OrderStatusTone.neutral,
    VoidCallback? onTap,
  }) =>
      OrderHistoryTileViewModel(
        title: 'Pedido $number',
        dateLabel: dateLabel,
        itemsLabel: itemsLabel,
        totalLabel: totalLabel,
        statusLabel: statusLabel,
        tone: tone,
        onTap: onTap,
      );
}
