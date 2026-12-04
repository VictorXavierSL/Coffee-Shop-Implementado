import 'package:flutter/foundation.dart';

/// Item do pedido como foi comprado (016 FR-007): foto, nome, tamanho com ml, quantidade, preço e
/// personalização. Textos sempre literais.
@immutable
class OrderItemTileViewModel {
  const OrderItemTileViewModel({
    required this.name,
    required this.sizeLabel,
    required this.quantityLabel,
    required this.priceLabel,
    required this.artKey,
    this.imageUrl,
    this.customization,
  });

  final String name;

  /// "M · 250 ml".
  final String sizeLabel;

  /// "2x".
  final String quantityLabel;

  /// "R$ 29,80".
  final String priceLabel;
  final String artKey;
  final String? imageUrl;
  final String? customization;
}
