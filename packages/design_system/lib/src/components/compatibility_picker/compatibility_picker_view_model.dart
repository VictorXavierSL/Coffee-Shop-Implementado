import 'package:flutter/widgets.dart';

/// Uma opção marcável (tipo, tamanho ou produto).
@immutable
class CompatibilityOption {
  const CompatibilityOption({required this.id, required this.label, required this.isSelected});
  final String id;
  final String label;
  final bool isSelected;
}

/// Um grupo de opções ("Tipos", "Tamanhos", "Produtos").
@immutable
class CompatibilityGroup {
  const CompatibilityGroup({required this.title, required this.options, required this.onToggle});
  final String title;
  final List<CompatibilityOption> options;
  final ValueChanged<String> onToggle;
}

/// Compatibilidade do cupom (025 US2): os grupos se somam por "e"; sem nada marcado, vale para
/// todos. Cupom já usado fica travado ([locked]) e mostra o motivo.
@immutable
class CompatibilityPickerViewModel {
  const CompatibilityPickerViewModel({
    required this.groups,
    required this.summary,
    this.locked = false,
    this.lockedText,
    this.warning,
  });

  final List<CompatibilityGroup> groups;

  /// "Vale para todos os cafés." ou "Vale para: Gelados e tamanho G.".
  final String summary;
  final bool locked;
  final String? lockedText;

  /// Ex.: "Nenhum produto ativo atende a estas restrições." (edge case do arquivado).
  final String? warning;
}
