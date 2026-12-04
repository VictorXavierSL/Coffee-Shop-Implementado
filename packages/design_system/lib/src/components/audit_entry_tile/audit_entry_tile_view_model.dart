import 'package:flutter/widgets.dart';

/// Uma linha do Registro de ações (024 FR-006). Todo texto vem do servidor e é mostrado como
/// texto puro (nunca HTML), inclusive o antes e o depois.
@immutable
class AuditEntryTileViewModel {
  const AuditEntryTileViewModel({
    required this.actionLabel,
    required this.adminLabel,
    required this.dateLabel,
    this.targetLabel,
    this.beforeText,
    this.afterText,
  });

  /// "Avançou a etapa do pedido" (ou o código da ação, se não houver texto).
  final String actionLabel;

  /// "@admin".
  final String adminLabel;

  /// "04/12 14:30".
  final String dateLabel;

  /// "Pedido ord_1003".
  final String? targetLabel;
  final String? beforeText;
  final String? afterText;
}
