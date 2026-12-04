import 'package:flutter/widgets.dart';

/// Um índice do Painel de ADM (024 FR-003): valor grande, rótulo e toque que leva à lista.
@immutable
class StatTileViewModel {
  const StatTileViewModel({
    required this.value,
    required this.label,
    required this.icon,
    this.highlight = false,
    this.onTap,
  });

  /// Já formatado ("R\$ 52,60", "3").
  final String value;
  final String label;
  final IconData icon;

  /// Análises pendentes acima de zero: destaque em cor de atenção.
  final bool highlight;
  final VoidCallback? onTap;
}
