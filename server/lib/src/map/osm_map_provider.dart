import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;

import 'map_provider.dart';
import 'palmas_area.dart';
import 'route_math.dart';

/// Provedor real (008 research A-2, aprovado pelo dono em 2026-12-03): trajeto pelo OSRM e
/// endereço pelo Nominatim, os dois do OpenStreetMap, gratuitos e sem chave. Tudo pedido **só
/// pelo servidor** (FR-003). As respostas são dados não confiáveis (R8): números validados, até
/// 5.000 pontos, dentro da caixa de Palmas; nenhum texto do serviço vai para o app.
class OsmMapProvider implements MapProvider {
  OsmMapProvider({
    http.Client? client,
    required this.routeUrl,
    required this.geocodeUrl,
    this.contact = '',
    this.timeout = const Duration(seconds: 5),
    DateTime Function()? now,
  })  : _client = client ?? http.Client(),
        _now = now ?? DateTime.now;

  final http.Client _client;
  final String routeUrl;
  final String geocodeUrl;
  final String contact;
  final Duration timeout;
  final DateTime Function() _now;
  DateTime? _lastGeocode;

  /// Quantas chamadas foram feitas (o teste do cache confere por aqui).
  int calls = 0;

  @override
  bool get simulated => false;

  Map<String, String> get _headers => {
        'accept': 'application/json',
        'user-agent': contact.isEmpty ? 'CoffeeShopDemo/1.4 (Mobile II)' : 'CoffeeShopDemo/1.4 (Mobile II; $contact)',
      };

  Future<Object?> _getJson(Uri uri) async {
    calls++;
    final http.Response response;
    try {
      response = await _client.get(uri, headers: _headers).timeout(timeout);
    } on TimeoutException {
      throw const MapUnavailable('tempo esgotado');
    } on Exception catch (e) {
      throw MapUnavailable(e.runtimeType.toString());
    }
    if (response.statusCode == 429) throw const MapUnavailable('limite de uso');
    if (response.statusCode >= 500) throw MapUnavailable('status ${response.statusCode}');
    try {
      return jsonDecode(utf8.decode(response.bodyBytes));
    } on FormatException {
      throw const MapUnavailable('resposta inválida');
    }
  }

  @override
  Future<MapRoute?> route(GeoPoint from, GeoPoint to) async {
    final coords = '${from.lng.toStringAsFixed(6)},${from.lat.toStringAsFixed(6)};'
        '${to.lng.toStringAsFixed(6)},${to.lat.toStringAsFixed(6)}';
    final uri = Uri.parse('$routeUrl/route/v1/driving/$coords')
        .replace(queryParameters: {'overview': 'full', 'geometries': 'geojson'});
    final json = await _getJson(uri);
    if (json is! Map) throw const MapUnavailable('resposta inválida');
    if (json['code'] == 'NoRoute' || json['code'] == 'NoSegment') return null;
    if (json['code'] != 'Ok') throw const MapUnavailable('código inesperado');
    final routes = json['routes'];
    if (routes is! List || routes.isEmpty || routes.first is! Map) return null;
    final r = routes.first as Map;
    final coordinates = (r['geometry'] is Map) ? (r['geometry'] as Map)['coordinates'] : null;
    final distance = r['distance'];
    final duration = r['duration'];
    if (coordinates is! List || distance is! num || duration is! num) {
      throw const MapUnavailable('resposta incompleta');
    }
    if (coordinates.length < 2 || coordinates.length > 5000) throw const MapUnavailable('geometria fora do limite');
    final points = <GeoPoint>[];
    for (final c in coordinates) {
      if (c is! List || c.length < 2 || c[0] is! num || c[1] is! num) throw const MapUnavailable('ponto inválido');
      final p = GeoPoint((c[1] as num).toDouble(), (c[0] as num).toDouble());
      if (!PalmasArea.nearPalmas(p)) throw const MapUnavailable('ponto fora da região');
      points.add(p);
    }
    // A geometria do OSRM começa e termina na rua mais próxima; o trajeto liga loja e destino.
    final full = [from, ...points, to];
    return MapRoute(
      points: full,
      distanceMeters: distance.round().clamp(0, 1000000),
      durationSeconds: duration.round().clamp(0, 86400),
    );
  }

  @override
  Future<GeoPoint?> geocode(GeoAddress address) async {
    // Política de uso do Nominatim: no máximo 1 pedido por segundo.
    final last = _lastGeocode;
    if (last != null) {
      final wait = const Duration(seconds: 1) - _now().difference(last);
      if (wait > Duration.zero) await Future<void>.delayed(wait);
    }
    _lastGeocode = _now();
    final uri = Uri.parse('$geocodeUrl/search').replace(queryParameters: {
      'format': 'json',
      'limit': '1',
      'countrycodes': 'br',
      'q': '${address.block}, ${address.district}, Palmas, Tocantins',
    });
    final json = await _getJson(uri);
    if (json is! List) throw const MapUnavailable('resposta inválida');
    if (json.isEmpty || json.first is! Map) return null;
    final first = json.first as Map;
    final lat = double.tryParse('${first['lat']}');
    final lng = double.tryParse('${first['lon']}');
    if (lat == null || lng == null) return null;
    final p = GeoPoint(lat, lng);
    return PalmasArea.contains(p) ? p : null;
  }
}
