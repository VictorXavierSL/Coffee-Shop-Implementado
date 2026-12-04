import 'package:flutter/foundation.dart';

/// Ponto do mapa simplificado (latitude e longitude, sem pacote de mapa).
typedef GeoXY = ({double lat, double lng});

/// Mapa simplificado (008 FR-011): plano B quando não há imagens do mapa real.
/// Desenha loja, destino, trajeto e entregador num fundo liso, com o aviso opcional.
@immutable
class SimpleMapViewModel {
  const SimpleMapViewModel({
    required this.store,
    this.destination,
    this.route = const [],
    this.courier,
    this.notice,
    this.storeLabel = 'Loja',
    this.onRetry,
  });

  final GeoXY store;
  final GeoXY? destination;
  final List<GeoXY> route;
  final GeoXY? courier;

  /// Ex.: "Mapa simplificado: o mapa real está indisponível agora."
  final String? notice;
  final String storeLabel;

  /// "Tentar de novo" (volta ao mapa real); `null` esconde o botão.
  final VoidCallback? onRetry;
}
