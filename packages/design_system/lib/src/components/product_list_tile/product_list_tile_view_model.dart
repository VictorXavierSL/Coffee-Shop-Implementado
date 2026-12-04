import 'package:flutter/widgets.dart';

/// Linha de produto (Favoritos da 006; busca e catálogo da 031): foto ou café desenhado, nome,
/// subtítulo, nota, preço e ações opcionais à direita (coração e/ou "+").
@immutable
class ProductListTileViewModel {
  const ProductListTileViewModel({
    required this.title,
    required this.subtitle,
    required this.priceLabel,
    this.rating,
    this.imageSource,
    this.isAvailable = true,
    this.isFavorite,
    this.onTap,
    this.heroTag,
    this.onFavorite,
    this.onAdd,
  });

  final String title;
  final String subtitle;

  /// Já formatado ("a partir de R$ 4,53").
  final String priceLabel;

  /// `null` ou 0 = sem nota na linha.
  final double? rating;
  final String? imageSource;
  final bool isAvailable;

  /// `null` = sem coração.
  final bool? isFavorite;

  final VoidCallback? onTap;

  /// 013: tag do Hero da foto (o id do produto).
  final Object? heroTag;
  final VoidCallback? onFavorite;

  /// `null` ou indisponível = sem "+".
  final VoidCallback? onAdd;

  bool get showsFavorite => isFavorite != null;
  bool get showsAdd => isAvailable && onAdd != null;
}
