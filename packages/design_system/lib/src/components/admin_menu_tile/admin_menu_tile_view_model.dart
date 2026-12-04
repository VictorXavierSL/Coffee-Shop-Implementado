import 'package:flutter/widgets.dart';

/// Um item do menu do Painel de ADM (024 FR-005): ícone, título, descrição curta e seta.
@immutable
class AdminMenuTileViewModel {
  const AdminMenuTileViewModel({
    required this.icon,
    required this.title,
    this.subtitle,
    this.badge,
    this.onTap,
  });

  final IconData icon;
  final String title;
  final String? subtitle;

  /// Contador à direita (ex.: análises pendentes); `null` esconde.
  final String? badge;
  final VoidCallback? onTap;
}
