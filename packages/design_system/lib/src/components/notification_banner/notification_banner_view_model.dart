import 'package:flutter/widgets.dart';

/// Aviso curto no topo (020 FR-007): a notificação mais recente e "+N" se vieram outras juntas.
@immutable
class NotificationBannerViewModel {
  const NotificationBannerViewModel({
    required this.icon,
    required this.title,
    required this.body,
    this.extraCount = 0,
    this.onTap,
    this.onDismiss,
  });

  final IconData icon;
  final String title;
  final String body;
  final int extraCount;
  final VoidCallback? onTap;
  final VoidCallback? onDismiss;

  /// "+2" (vazio quando só uma).
  String? get extraLabel => extraCount > 0 ? '+$extraCount' : null;

  /// Tempo na tela.
  static const duration = Duration(seconds: 4);
}
