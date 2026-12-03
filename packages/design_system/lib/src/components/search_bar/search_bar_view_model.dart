import 'package:flutter/widgets.dart';

/// - [homeTrigger] → a barra escura da Home: só aparência, o toque abre a busca (031 FR-015).
/// - [active]      → o campo da tela de busca, com voltar, "×" e foco.
enum SearchBarMode { homeTrigger, active }

@immutable
class SearchBarViewModel {
  const SearchBarViewModel({
    required this.mode,
    this.hint = 'Buscar café',
    this.initialValue = '',
    this.maxLength = 50,
    this.autofocus = false,
    this.onTap,
    this.onBack,
    this.onChanged,
    this.onSubmitted,
    this.onClear,
  });

  final SearchBarMode mode;
  final String hint;
  final String initialValue;

  /// Limite do termo (contrato 1.2.0).
  final int maxLength;
  final bool autofocus;

  /// [SearchBarMode.homeTrigger]: abre a busca.
  final VoidCallback? onTap;

  /// Voltar (seta à esquerda); `null` = sem seta.
  final VoidCallback? onBack;
  final ValueChanged<String>? onChanged;
  final ValueChanged<String>? onSubmitted;

  /// "×": a barra se esvazia e avisa a cena.
  final VoidCallback? onClear;

  bool get isTrigger => mode == SearchBarMode.homeTrigger;
}
