import 'package:flutter/foundation.dart';

/// Resumo do mapa (008): etapa, "3,2 km · 12 min" e o entregador.
@immutable
class MapSummaryViewModel {
  const MapSummaryViewModel({required this.stage, this.detail, this.courierName});

  final String stage;

  /// Ex.: "3,2 km · 12 min"; `null` na retirada ou depois da chegada.
  final String? detail;
  final String? courierName;
}
