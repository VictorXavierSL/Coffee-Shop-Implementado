import 'route_math.dart';

/// Área atendida: polígono simplificado do município de Palmas-TO, só a parte urbana a leste do
/// lago (Plano Diretor, Taquaralto, Aurenys, Taquari e Buritirana). Ver `docs/SIMULACOES.md`.
abstract final class PalmasArea {
  /// Loja (Praça dos Girassóis; ponto da spec 008, conferido em 2026-12-03 perto do Palácio Araguaia).
  static const store = GeoPoint(-10.1845, -48.3336);

  /// Vértices (lat, lng) no sentido horário. A borda oeste segue a margem do lago.
  static const polygon = [
    GeoPoint(-10.080, -48.365),
    GeoPoint(-10.080, -48.250),
    GeoPoint(-10.200, -48.215),
    GeoPoint(-10.350, -48.195),
    GeoPoint(-10.480, -48.245),
    GeoPoint(-10.480, -48.335),
    GeoPoint(-10.300, -48.360),
    GeoPoint(-10.220, -48.372),
    GeoPoint(-10.150, -48.372),
  ];

  /// Ponto dentro do polígono (raio cruzando as arestas).
  static bool contains(GeoPoint p) {
    var inside = false;
    for (var i = 0, j = polygon.length - 1; i < polygon.length; j = i++) {
      final a = polygon[i], b = polygon[j];
      final crosses = (a.lat > p.lat) != (b.lat > p.lat) &&
          p.lng < (b.lng - a.lng) * (p.lat - a.lat) / (b.lat - a.lat) + a.lng;
      if (crosses) inside = !inside;
    }
    return inside;
  }

  /// Caixa larga ao redor de Palmas para validar respostas do serviço de mapa (R8).
  static bool nearPalmas(GeoPoint p) => p.lat > -10.6 && p.lat < -9.9 && p.lng > -48.6 && p.lng < -48.0;
}
