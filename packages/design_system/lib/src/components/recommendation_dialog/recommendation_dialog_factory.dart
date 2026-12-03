import 'package:flutter/widgets.dart';

import 'recommendation_dialog_view_model.dart';

abstract final class RecommendationDialogFactory {
  /// Indicação a partir de um café pedido ([basedOn]) e da relação (`category` ou `bean`); sem
  /// base, é o mais pedido da loja.
  static RecommendationDialogViewModel make({
    required String productName,
    String? basedOn,
    String? relation,
    String? imageSource,
    VoidCallback? onView,
    VoidCallback? onDismiss,
  }) {
    final reason = basedOn == null
        ? 'Um dos mais pedidos da loja'
        : relation == 'bean'
            ? 'Mesmo grão do $basedOn, que você já pediu'
            : 'Porque você pediu $basedOn';
    return RecommendationDialogViewModel(
      productName: productName,
      reason: reason,
      imageSource: imageSource,
      onView: onView,
      onDismiss: onDismiss,
    );
  }
}
