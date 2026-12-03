import 'package:flutter/widgets.dart';

/// Últimas buscas (031 US2), mais nova primeiro. Os termos aparecem só como texto.
@immutable
class SearchHistoryListViewModel {
  const SearchHistoryListViewModel({
    required this.title,
    required this.entries,
    this.onSelected,
    this.onClear,
  });

  final String title;
  final List<String> entries;
  final ValueChanged<String>? onSelected;

  /// "Limpar"; `null` = sem o botão.
  final VoidCallback? onClear;

  bool get isEmpty => entries.isEmpty;
}
