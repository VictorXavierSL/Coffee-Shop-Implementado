import 'package:flutter/widgets.dart';

import 'admin_product_tile_view_model.dart';

abstract final class AdminProductTileFactory {
  static const lossText = 'Este tamanho dá prejuízo.';

  /// [prices] na ordem P, M, G, já formatados ("P R$ 9,90"). [hasLoss] liga o aviso de prejuízo.
  static AdminProductTileViewModel make({
    required String name,
    required String category,
    required List<String> prices,
    required AdminProductTileStatus status,
    bool hasLoss = false,
    VoidCallback? onTap,
  }) =>
      AdminProductTileViewModel(
        name: name,
        categoryLabel: category,
        pricesLabel: prices.join(' · '),
        status: status,
        statusLabel: switch (status) {
          AdminProductTileStatus.active => 'Ativo',
          AdminProductTileStatus.unavailable => 'Indisponível',
          AdminProductTileStatus.archived => 'Arquivado',
        },
        lossWarning: hasLoss ? lossText : null,
        onTap: onTap,
      );
}
