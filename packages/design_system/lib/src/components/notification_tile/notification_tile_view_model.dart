import 'package:flutter/widgets.dart';

/// Uma notificação na lista (020). Título e texto aparecem literalmente (texto puro).
@immutable
class NotificationTileViewModel {
  const NotificationTileViewModel({
    required this.icon,
    required this.title,
    required this.body,
    required this.timeLabel,
    this.unread = false,
    this.onTap,
  });

  final IconData icon;
  final String title;
  final String body;

  /// Já formatado pela cena ("há 5 min").
  final String timeLabel;

  /// Não lida: fundo destacado, título em negrito e o ponto.
  final bool unread;
  final VoidCallback? onTap;
}
