import 'package:flutter/widgets.dart';

import 'saved_card_tile_view_model.dart';

abstract final class SavedCardTileFactory {
  static SavedCardTileViewModel make({
    required String brandLabel,
    required String last4,
    required String holderName,
    required String expiry,
    bool isRemoving = false,
    VoidCallback? onRemove,
  }) =>
      SavedCardTileViewModel(
        title: '$brandLabel •••• $last4',
        subtitle: '${holderName.toUpperCase()} · $expiry',
        removeLabel: 'Remover $brandLabel •••• $last4',
        isRemoving: isRemoving,
        onRemove: onRemove,
      );
}
