import 'package:flutter/widgets.dart';

import 'search_history_list_view_model.dart';

abstract final class SearchHistoryListFactory {
  /// "Buscas recentes" com "Limpar".
  static SearchHistoryListViewModel recent({
    required List<String> entries,
    ValueChanged<String>? onSelected,
    VoidCallback? onClear,
  }) =>
      SearchHistoryListViewModel(
        title: 'Buscas recentes',
        entries: List.unmodifiable(entries),
        onSelected: onSelected,
        onClear: onClear,
      );
}
