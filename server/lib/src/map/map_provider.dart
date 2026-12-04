import 'palmas_area.dart';
import 'route_math.dart';

/// Trajeto achado pelo provedor (008 research R2).
class MapRoute {
  const MapRoute({required this.points, required this.distanceMeters, required this.durationSeconds});
  final List<GeoPoint> points;
  final int distanceMeters;
  final int durationSeconds;
}

/// Endereço usado para achar o ponto (014-B). Só campos já validados pela 014.
class GeoAddress {
  const GeoAddress({required this.cep, required this.street, required this.district, required this.block, required this.lot});
  final String cep;
  final String street;
  final String district;
  final String block;
  final String lot;

  /// Chave do cache `map_geocodes` (normalizada).
  String get key => [cep, street, block, lot].map((s) => s.trim().toLowerCase().replaceAll(RegExp(r'\s+'), ' ')).join('|');
}

/// O serviço de mapa não respondeu, deu erro ou limite: o servidor usa o plano B.
class MapUnavailable implements Exception {
  const MapUnavailable(this.reason);
  final String reason;

  @override
  String toString() => 'MapUnavailable($reason)';
}

/// Ponto de extensão do mapa (008 FR-005, princípio VII).
abstract interface class MapProvider {
  /// Trajeto pelas ruas. `null` = não há caminho (ex.: ponto no lago, `422 no_route`).
  /// [MapUnavailable] = serviço fora; o chamador cai no plano B.
  Future<MapRoute?> route(GeoPoint from, GeoPoint to);

  /// Ponto do endereço. `null` = não achado. [MapUnavailable] = serviço fora.
  Future<GeoPoint?> geocode(GeoAddress address);

  /// `true` quando o trajeto devolvido é o aproximado (plano B).
  bool get simulated;
}

/// Plano B e modo de demonstração (`MAP_PROVIDER=simulated`): trajeto aproximado em "L" pelas
/// quadras (distância em linha reta × 1,3) e ponto pelo centro do setor. Determinístico.
class SimulatedMapProvider implements MapProvider {
  const SimulatedMapProvider();

  /// Velocidade média da moto na cidade (m/s ≈ 25 km/h).
  static const speed = 7.0;

  /// Centros aproximados dos setores das contas de demonstração e de outros conhecidos
  /// (conferidos no OpenStreetMap em 2026-12-03; ver `docs/SIMULACOES.md`).
  static const sectors = <String, GeoPoint>{
    'plano diretor norte': GeoPoint(-10.1789, -48.3276),
    'plano diretor sul': GeoPoint(-10.1948, -48.3360),
    'centro (taquaralto)': GeoPoint(-10.3345, -48.2926),
    'taquaralto': GeoPoint(-10.3345, -48.2926),
  };

  /// Pontos das contas do seed (por CEP), os mesmos do `docs/SIMULACOES.md`.
  static const byCep = <String, GeoPoint>{
    '77006002': GeoPoint(-10.1789, -48.3276), // 104 Norte (Ana)
    '77064540': GeoPoint(-10.3345, -48.2926), // Taquaralto (Bia)
    '77015202': GeoPoint(-10.1948, -48.3360), // ACSU SO 20 (Caio)
    '77001002': PalmasArea.store,
  };

  @override
  bool get simulated => true;

  @override
  Future<MapRoute?> route(GeoPoint from, GeoPoint to) async => approximate(from, to);

  static MapRoute approximate(GeoPoint from, GeoPoint to) {
    final corner = GeoPoint(to.lat, from.lng);
    final points = from == to ? [from, to] : [from, corner, to];
    final straight = RouteMath.distance(from, to);
    final meters = (straight * 1.3).round();
    return MapRoute(points: points, distanceMeters: meters, durationSeconds: (meters / speed).round());
  }

  @override
  Future<GeoPoint?> geocode(GeoAddress address) async => approximatePoint(address);

  /// Ponto do CEP conhecido, senão o centro do setor, senão `null`.
  static GeoPoint? approximatePoint(GeoAddress address) =>
      byCep[address.cep] ?? sectors[address.district.trim().toLowerCase()];
}
