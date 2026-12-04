import 'package:flutter/widgets.dart';

import 'product_list_tile_view_model.dart';

abstract final class ProductListTileFactory {
  /// Produto disponível. Passe [isFavorite] para o coração e [onAdd] para o "+".
  static ProductListTileViewModel make({
    required String title,
    required String subtitle,
    required String priceLabel,
    double? rating,
    String? imageSource,
    bool? isFavorite,
    VoidCallback? onTap,
    Object? heroTag,
    VoidCallback? onFavorite,
    VoidCallback? onAdd,
  }) =>
      ProductListTileViewModel(
        title: title,
        subtitle: subtitle,
        priceLabel: priceLabel,
        rating: rating,
        imageSource: imageSource,
        isFavorite: isFavorite,
        onTap: onTap,
      heroTag: heroTag,
        onFavorite: onFavorite,
        onAdd: onAdd,
      );

  /// Indisponível: aparece esmaecido e sem "+"; o coração (se houver) continua.
  static ProductListTileViewModel unavailable({
    required String title,
    required String subtitle,
    String priceLabel = 'Indisponível',
    double? rating,
    String? imageSource,
    bool? isFavorite,
    VoidCallback? onTap,
    Object? heroTag,
    VoidCallback? onFavorite,
  }) =>
      ProductListTileViewModel(
        title: title,
        subtitle: subtitle,
        priceLabel: priceLabel,
        rating: rating,
        imageSource: imageSource,
        isAvailable: false,
        isFavorite: isFavorite,
        onTap: onTap,
      heroTag: heroTag,
        onFavorite: onFavorite,
      );
}
