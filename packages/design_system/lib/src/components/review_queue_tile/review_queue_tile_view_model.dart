import 'package:flutter/widgets.dart';

/// Grupo da fila de revisão (016 FR-028), que define a cor da faixa lateral.
enum ReviewQueuePriority { divergence, notReceived, awaiting }

/// Um pedido na fila de análise humana do Painel de ADM (025 US4).
@immutable
class ReviewQueueTileViewModel {
  const ReviewQueueTileViewModel({
    required this.reasonLabel,
    required this.orderLabel,
    required this.customerLabel,
    required this.totalLabel,
    required this.waitingLabel,
    required this.priority,
    this.onTap,
  });

  /// "Divergência", "Não recebido", "Recusado" ou "Aguardando confirmação".
  final String reasonLabel;

  /// "Pedido 1003".
  final String orderLabel;
  final String customerLabel;
  final String totalLabel;

  /// "Na fila há 25 min".
  final String waitingLabel;
  final ReviewQueuePriority priority;
  final VoidCallback? onTap;
}
