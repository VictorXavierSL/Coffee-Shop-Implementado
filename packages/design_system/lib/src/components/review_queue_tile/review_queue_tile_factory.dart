import 'package:flutter/widgets.dart';

import 'review_queue_tile_view_model.dart';

abstract final class ReviewQueueTileFactory {
  /// [reason] é o código do servidor (`divergence`, `not_received`, `refused`,
  /// `awaiting_confirmation`); [waiting] é o tempo desde a entrada na fila.
  static ReviewQueueTileViewModel make({
    required String reason,
    required String orderLabel,
    required String customer,
    required String total,
    required Duration waiting,
    VoidCallback? onTap,
  }) =>
      ReviewQueueTileViewModel(
        reasonLabel: reasonLabel(reason),
        orderLabel: orderLabel,
        customerLabel: customer,
        totalLabel: total,
        waitingLabel: 'Na fila há ${_duration(waiting)}',
        priority: switch (reason) {
          'divergence' => ReviewQueuePriority.divergence,
          'not_received' || 'refused' || 'absent' => ReviewQueuePriority.notReceived,
          _ => ReviewQueuePriority.awaiting,
        },
        onTap: onTap,
      );

  static String reasonLabel(String reason) => switch (reason) {
        'divergence' => 'Divergência',
        'not_received' => 'Não recebido',
        'refused' => 'Recusado',
        'absent' => 'Cliente ausente', // 028
        'awaiting_confirmation' => 'Aguardando confirmação',
        _ => reason,
      };

  static String _duration(Duration d) {
    if (d.inMinutes < 1) return 'menos de 1 min';
    if (d.inMinutes < 60) return '${d.inMinutes} min';
    if (d.inHours < 24) return '${d.inHours} h ${d.inMinutes % 60} min';
    return '${d.inDays} ${d.inDays == 1 ? 'dia' : 'dias'}';
  }
}
