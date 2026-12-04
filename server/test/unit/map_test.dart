import 'dart:convert';

import 'package:coffee_server/server.dart';
import 'package:coffee_server/src/orders/pricing.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:test/test.dart';

void main() {
  const store = PalmasArea.store;
  const ana = GeoPoint(-10.1789, -48.3276);
  const taquaralto = GeoPoint(-10.3345, -48.2926);

  group('RouteMath (008 T006)', () {
    test('distância em linha reta da loja à 104 Norte ≈ 0,9 km', () {
      expect(RouteMath.distance(store, ana), inInclusiveRange(800, 1000));
    });

    test('ponto a uma fração fica sobre a linha', () {
      final line = [store, const GeoPoint(-10.3345, -48.3336), taquaralto];
      for (final f in [0.0, 0.1, 0.5, 0.73, 1.0]) {
        expect(RouteMath.distanceToLine(RouteMath.pointAt(line, f), line), lessThan(1), reason: '$f');
      }
      expect(RouteMath.pointAt(line, 0), store);
      expect(RouteMath.pointAt(line, 1), taquaralto);
    });
  });

  group('PalmasArea (008 R6)', () {
    test('loja, 104 Norte e Taquaralto dentro; Paraíso e o meio do lago fora', () {
      expect(PalmasArea.contains(store), isTrue);
      expect(PalmasArea.contains(ana), isTrue);
      expect(PalmasArea.contains(taquaralto), isTrue);
      expect(PalmasArea.contains(const GeoPoint(-10.1757, -48.8823)), isFalse);
      expect(PalmasArea.contains(const GeoPoint(-10.20, -48.40)), isFalse);
    });
  });

  group('SimulatedMapProvider (plano B)', () {
    test('trajeto em "L" começa na loja, termina no destino, distância × 1,3', () async {
      final r = (await const SimulatedMapProvider().route(store, taquaralto))!;
      expect(r.points.first, store);
      expect(r.points.last, taquaralto);
      expect(r.distanceMeters, (RouteMath.distance(store, taquaralto) * 1.3).round());
      expect(r.durationSeconds, greaterThan(0));
    });
  });

  group('OsmMapProvider (008 T018) com cliente falso', () {
    OsmMapProvider provider(http.Client client) =>
        OsmMapProvider(client: client, routeUrl: 'https://osrm.test', geocodeUrl: 'https://nominatim.test');

    test('trajeto válido vira MapRoute ligando loja e destino; User-Agent identificado', () async {
      late http.Request seen;
      final p = provider(MockClient((req) async {
        seen = req;
        return http.Response(
            jsonEncode({
              'code': 'Ok',
              'routes': [
                {
                  'distance': 1450.4,
                  'duration': 210.2,
                  'geometry': {
                    'coordinates': [
                      [-48.3335, -10.1846],
                      [-48.3300, -10.1810],
                      [-48.3277, -10.1790],
                    ],
                  },
                },
              ],
            }),
            200);
      }));
      final r = (await p.route(store, ana))!;
      expect((r.distanceMeters, r.durationSeconds), (1450, 210));
      expect(r.points.first, store);
      expect(r.points.last, ana);
      expect(seen.headers['user-agent'], startsWith('CoffeeShopDemo'));
      expect(seen.url.path, contains('/route/v1/driving/'));
    });

    test('NoRoute → null; 429, 500, tempo e geometria fora de Palmas → MapUnavailable', () async {
      expect(await provider(MockClient((_) async => http.Response('{"code":"NoRoute"}', 200))).route(store, ana), isNull);
      for (final response in [http.Response('limite', 429), http.Response('erro', 500), http.Response('<html>', 200)]) {
        await expectLater(provider(MockClient((_) async => response)).route(store, ana), throwsA(isA<MapUnavailable>()));
      }
      final far = jsonEncode({
        'code': 'Ok',
        'routes': [
          {
            'distance': 1,
            'duration': 1,
            'geometry': {
              'coordinates': [
                [0, 0],
                [1, 1],
              ],
            },
          },
        ],
      });
      await expectLater(
          provider(MockClient((_) async => http.Response(far, 200))).route(store, ana), throwsA(isA<MapUnavailable>()));
    });

    test('endereço: ponto em Palmas aceito; fora da área → null; parâmetros codificados', () async {
      late Uri url;
      final ok = provider(MockClient((req) async {
        url = req.url;
        return http.Response(jsonEncode([{'lat': '-10.1789', 'lon': '-48.3276'}]), 200);
      }));
      const address = GeoAddress(cep: '77006002', street: 'Alameda 5', district: 'Plano Diretor Norte', block: "Quadra 104 Norte' OR 1=1", lot: '10');
      expect(await ok.geocode(address), const GeoPoint(-10.1789, -48.3276));
      expect(url.queryParameters['q'], contains("' OR 1=1"));
      final outside = provider(MockClient((_) async => http.Response(jsonEncode([{'lat': '-10.1757', 'lon': '-48.8823'}]), 200)));
      expect(await outside.geocode(address), isNull);
    });
  });

  group('Taxa pela distância (008 T021, A-3)', () {
    const rule = DeliveryFeeRule();
    test('R\$ 5 até 3 km; + R\$ 1 por km ou fração; teto R\$ 15; de = cobrada + R\$ 2', () {
      expect(rule.chargedCents(null), 500);
      expect(rule.chargedCents(3000), 500);
      expect(rule.chargedCents(3001), 600);
      expect(rule.chargedCents(14000), 1500);
      expect(rule.chargedCents(8200), 1100);
      expect(rule.chargedCents(40000), 1500);
      expect(rule.originalCents(3000), 700);
    });

    test('lê os valores do settings', () {
      final r = DeliveryFeeRule.fromSettings({
        'delivery_fee': '5.00',
        'delivery_fee_original': '7.00',
        'delivery_fee_base': '6.00',
        'delivery_fee_base_km': '2',
        'delivery_fee_per_km': '1.50',
        'delivery_fee_max': '20.00',
      });
      expect((r.baseCents, r.baseMeters, r.perKmCents, r.maxCents, r.promoCents), (600, 2000, 150, 2000, 200));
    });
  });

  test('etapa e progresso do entregador (008 R5)', () {
    final now = DateTime.utc(2026, 12, 3, 12);
    expect(MapService.progress('preparing', now: now, durationSeconds: 600), 0);
    expect(MapService.progress('on_the_way', outAt: now.subtract(const Duration(minutes: 5)), now: now, durationSeconds: 600), 0.5);
    expect(MapService.progress('on_the_way', outAt: now.subtract(const Duration(hours: 1)), now: now, durationSeconds: 600), 0.95);
    expect(MapService.progress('at_door', now: now, durationSeconds: 600), 1);
    expect(MapService.stageLabel('on_the_way', delivery: true), 'Saiu para entrega');
  });
}
