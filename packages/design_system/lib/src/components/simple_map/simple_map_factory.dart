import 'package:flutter/foundation.dart';

import 'simple_map_view_model.dart';

abstract final class SimpleMapFactory {
  static const fallbackNotice = 'Mapa simplificado: o mapa real está indisponível agora.';

  /// Entrega: trajeto, destino e entregador.
  static SimpleMapViewModel delivery({
    required GeoXY store,
    required GeoXY destination,
    List<GeoXY> route = const [],
    GeoXY? courier,
    bool showNotice = true,
    VoidCallback? onRetry,
  }) =>
      SimpleMapViewModel(
        store: store,
        destination: destination,
        route: route,
        courier: courier,
        notice: showNotice ? fallbackNotice : null,
        onRetry: onRetry,
      );

  /// Retirada: só a loja, com "Retire aqui".
  static SimpleMapViewModel pickUp({required GeoXY store, bool showNotice = true, VoidCallback? onRetry}) =>
      SimpleMapViewModel(
        store: store,
        storeLabel: 'Retire aqui',
        notice: showNotice ? fallbackNotice : null,
        onRetry: onRetry,
      );
}
