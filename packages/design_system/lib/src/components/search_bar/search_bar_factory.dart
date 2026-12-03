import 'package:flutter/widgets.dart';

import 'search_bar_view_model.dart';

abstract final class SearchBarFactory {
  /// Barra da Home que abre a busca.
  static SearchBarViewModel homeTrigger({String hint = 'Buscar café', VoidCallback? onTap}) =>
      SearchBarViewModel(mode: SearchBarMode.homeTrigger, hint: hint, onTap: onTap);

  /// Campo da tela de busca (foco ao abrir).
  static SearchBarViewModel active({
    String hint = 'Buscar café',
    String initialValue = '',
    bool autofocus = true,
    VoidCallback? onBack,
    ValueChanged<String>? onChanged,
    ValueChanged<String>? onSubmitted,
    VoidCallback? onClear,
  }) =>
      SearchBarViewModel(
        mode: SearchBarMode.active,
        hint: hint,
        initialValue: initialValue,
        autofocus: autofocus,
        onBack: onBack,
        onChanged: onChanged,
        onSubmitted: onSubmitted,
        onClear: onClear,
      );
}
