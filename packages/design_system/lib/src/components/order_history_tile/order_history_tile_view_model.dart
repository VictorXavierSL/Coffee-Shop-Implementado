import 'package:flutter/widgets.dart';

/// Tom da etiqueta de situação (prévia 04: neutro, ok verde, problema vermelho).
enum OrderStatusTone { neutral, ok, bad }

/// Um pedido no histórico do perfil (010). Textos já formatados pela cena (R$ no padrão brasileiro).
@immutable
class OrderHistoryTileViewModel {
  const OrderHistoryTileViewModel({
    required this.title,
    required this.dateLabel,
    required this.itemsLabel,
    required this.totalLabel,
    required this.statusLabel,
    this.tone = OrderStatusTone.neutral,
    this.onTap,
  });

  /// "Pedido 1001".
  final String title;
  final String dateLabel;

  /// "Caffe Mocha M ×2 + 1 item".
  final String itemsLabel;
  final String totalLabel;
  final String statusLabel;
  final OrderStatusTone tone;
  final VoidCallback? onTap;
}
