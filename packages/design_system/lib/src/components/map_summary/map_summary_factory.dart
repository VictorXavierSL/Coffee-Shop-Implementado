import 'map_summary_view_model.dart';

abstract final class MapSummaryFactory {
  /// Distância em km com vírgula ("3,2 km"; abaixo de 1 km, em metros) e minutos restantes.
  static MapSummaryViewModel make({required String stage, int? distanceMeters, int? etaMinutes, String? courierName}) {
    final parts = <String>[
      if (distanceMeters != null) distanceLabel(distanceMeters),
      if (etaMinutes != null) '$etaMinutes min',
    ];
    return MapSummaryViewModel(stage: stage, detail: parts.isEmpty ? null : parts.join(' · '), courierName: courierName);
  }

  static String distanceLabel(int meters) =>
      meters < 1000 ? '$meters m' : '${(meters / 1000).toStringAsFixed(1).replaceAll('.', ',')} km';
}
