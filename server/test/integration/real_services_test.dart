@Tags(['servico-real'])
library;

import 'dart:io';

import 'package:coffee_server/server.dart';
import 'package:test/test.dart';

/// 009 T013, decisão A-2 (fecha 008 T025): o mapa e o CEP de verdade, **só à mão**. Fora da
/// esteira normal porque dependem da internet e de serviços de terceiros (OSRM, Nominatim, ViaCEP).
///
/// Rodar: `ESTEIRA_SERVICO_REAL=1 dart test --run-skipped -t servico-real` na pasta `server`, ou
/// `tool/esteira.ps1 -Etapa servico-real`.
void main() {
  final ligado = Platform.environment['ESTEIRA_SERVICO_REAL'] == '1';
  final pular = ligado ? false : 'serviço real: só com ESTEIRA_SERVICO_REAL=1 (decisão A-2)';
  final config = Config(databasePassword: '');

  test('ViaCEP: 77006-002 é Palmas-TO', () async {
    final r = await ViaCepProvider().lookup('77006002');
    expect(r.found, isTrue);
    expect((r.city, r.state), ('Palmas', 'TO'));
  }, skip: pular);

  test('OSRM: rota da Praça dos Girassóis à Quadra 104 Norte, com distância e tempo', () async {
    final osm = OsmMapProvider(routeUrl: config.mapRouteUrl, geocodeUrl: config.mapGeocodeUrl);
    final rota = await osm.route(const GeoPoint(-10.1846, -48.3336), const GeoPoint(-10.1760, -48.3290));
    expect(rota, isNotNull);
    expect(rota!.points.length, greaterThan(1));
    expect(rota.distanceMeters, inInclusiveRange(200, 20000));
    expect(rota.durationSeconds, greaterThan(0));
  }, skip: pular);

  test('Nominatim: um endereço de Palmas vira ponto dentro da cidade', () async {
    final osm = OsmMapProvider(routeUrl: config.mapRouteUrl, geocodeUrl: config.mapGeocodeUrl);
    final p = await osm.geocode(const GeoAddress(
        cep: '77006002', street: 'Avenida Juscelino Kubitschek', district: 'Plano Diretor Sul', block: '104 Sul', lot: '1'));
    expect(p, isNotNull);
    expect(p!.lat, inInclusiveRange(-10.5, -10.0));
    expect(p.lng, inInclusiveRange(-48.6, -48.1));
  }, skip: pular);
}
