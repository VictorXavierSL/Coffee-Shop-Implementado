import 'compatibility_picker_view_model.dart';

abstract final class CompatibilityPickerFactory {
  static const lockedText = 'Cupom já usado: desconto e compatibilidade ficam travados. Para mudar, crie outro cupom.';

  /// O resumo junta só os grupos com algo marcado, ligados por "e".
  static CompatibilityPickerViewModel make({
    required List<CompatibilityGroup> groups,
    bool locked = false,
    String? warning,
  }) {
    final parts = [
      for (final g in groups)
        if (g.options.any((o) => o.isSelected))
          '${g.title.toLowerCase()}: ${g.options.where((o) => o.isSelected).map((o) => o.label).join(', ')}',
    ];
    return CompatibilityPickerViewModel(
      groups: groups,
      summary: parts.isEmpty ? 'Sem restrição: vale para todos os cafés.' : 'Vale quando o item atende a ${parts.join(' e ')}.',
      locked: locked,
      lockedText: locked ? lockedText : null,
      warning: warning,
    );
  }
}
