import 'order_item_tile_view_model.dart';

abstract final class OrderItemTileFactory {
  static OrderItemTileViewModel make({
    required String name,
    required String size,
    int? sizeMl,
    required int quantity,
    required double lineTotal,
    String? imageUrl,
    String? customization,
    String? artKey,
  }) =>
      OrderItemTileViewModel(
        name: name,
        sizeLabel: sizeMl == null ? size : '$size · $sizeMl ml',
        quantityLabel: '${quantity}x',
        priceLabel: 'R\$ ${lineTotal.toStringAsFixed(2).replaceAll('.', ',')}',
        artKey: artKey ?? name,
        imageUrl: imageUrl,
        customization: customization == null || customization.trim().isEmpty ? null : customization,
      );
}
