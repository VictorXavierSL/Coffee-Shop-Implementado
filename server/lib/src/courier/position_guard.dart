import '../map/route_math.dart';

/// Pontos do GPS do entregador (028 R3): dentro do retângulo de Palmas e sem "pulos" impossíveis.
abstract final class PositionGuard {
  static const minLat = -10.5, maxLat = -9.95, minLng = -48.5, maxLng = -48.15;

  /// Acima disso o ponto é recusado (moto na cidade nunca chega lá).
  static const maxSpeedKmh = 150.0;

  static bool inPalmas(double lat, double lng) => lat >= minLat && lat <= maxLat && lng >= minLng && lng <= maxLng;

  /// `true` quando o ponto novo é possível a partir do anterior.
  static bool plausible(({double lat, double lng, DateTime at})? last, double lat, double lng, DateTime at) {
    if (last == null) return true;
    final meters = RouteMath.distance(GeoPoint(last.lat, last.lng), GeoPoint(lat, lng));
    final seconds = at.difference(last.at).inMilliseconds / 1000;
    if (seconds <= 0) return meters < 50; // mesmo instante (ou fora de ordem): só se quase não andou
    return meters / seconds * 3.6 <= maxSpeedKmh;
  }
}
