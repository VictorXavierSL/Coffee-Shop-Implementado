import 'package:flutter/widgets.dart';

/// Um atalho da conta no perfil (010): ícone, rótulo, valor à direita (ex.: "Desligado") e seta.
@immutable
class ShortcutRowViewModel {
  const ShortcutRowViewModel({
    required this.icon,
    required this.label,
    this.trailing,
    this.destructive = false,
    this.showChevron = true,
    this.onTap,
  });

  final IconData icon;
  final String label;
  final String? trailing;

  /// "Sair" e "Excluir minha conta": texto em vermelho.
  final bool destructive;
  final bool showChevron;
  final VoidCallback? onTap;
}
