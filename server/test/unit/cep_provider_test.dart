import 'dart:async';
import 'dart:convert';

import 'package:coffee_server/src/address/cep_provider.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:test/test.dart';

/// 014-A T006: o ViaCEP atrás de um servidor HTTP falso, e o provedor simulado.
void main() {
  group('ViaCepProvider', () {
    test('monta a URL só com os 8 dígitos e lê cidade, UF, rua e setor', () async {
      Uri? asked;
      final provider = ViaCepProvider(
        client: MockClient((r) async {
          asked = r.url;
          return http.Response(
              jsonEncode({'localidade': 'Palmas', 'uf': 'TO', 'logradouro': 'Praça Girassóis', 'bairro': 'Plano Diretor Norte'}),
              200,
              headers: {'content-type': 'application/json; charset=utf-8'});
        }),
      );
      final r = await provider.lookup('77001002');
      expect(asked.toString(), 'https://viacep.com.br/ws/77001002/json/');
      expect((r.found, r.city, r.state, r.street, r.district), (true, 'Palmas', 'TO', 'Praça Girassóis', 'Plano Diretor Norte'));
      expect(provider.calls, 1);
    });

    test('CEP que não tem 8 dígitos nunca vira URL', () async {
      var called = false;
      final provider = ViaCepProvider(client: MockClient((_) async {
        called = true;
        return http.Response('{}', 200);
      }));
      for (final evil in ['7700100', '77001-002', '../../x', '77001002?a=1', '7700100%2F']) {
        expect(() => provider.lookup(evil), throwsArgumentError, reason: evil);
      }
      expect(called, isFalse);
    });

    test('{"erro": true} e {"erro": "true"} → não encontrado; 400 → não encontrado', () async {
      for (final body in ['{"erro": true}', '{"erro": "true"}']) {
        final p = ViaCepProvider(client: MockClient((_) async => http.Response(body, 200)));
        expect((await p.lookup('77060000')).found, isFalse, reason: body);
      }
      final bad = ViaCepProvider(client: MockClient((_) async => http.Response('', 400)));
      expect((await bad.lookup('77060000')).found, isFalse);
    });

    test('tempo esgotado, erro 5xx, resposta que não é JSON ou incompleta → plano B (CepUnavailable)', () async {
      final slow = ViaCepProvider(
        timeout: const Duration(milliseconds: 20),
        client: MockClient((_) => Completer<http.Response>().future),
      );
      await expectLater(slow.lookup('77001002'), throwsA(isA<CepUnavailable>()));
      for (final response in [
        http.Response('', 503),
        http.Response('<html>', 200),
        http.Response('[1,2]', 200),
        http.Response('{"uf": "TO"}', 200),
      ]) {
        final p = ViaCepProvider(client: MockClient((_) async => response));
        await expectLater(p.lookup('77001002'), throwsA(isA<CepUnavailable>()), reason: response.body);
      }
    });

    test('falha de rede → plano B', () async {
      final p = ViaCepProvider(client: MockClient((_) async => throw http.ClientException('sem rede')));
      await expectLater(p.lookup('77001002'), throwsA(isA<CepUnavailable>()));
    });
  });

  group('SimulatedCepProvider (plano B e base de demonstração)', () {
    test('faixa de Palmas: 77000-000 a 77299-999', () {
      expect(SimulatedCepProvider.inPalmasRange('77000000'), isTrue);
      expect(SimulatedCepProvider.inPalmasRange('77299999'), isTrue);
      expect(SimulatedCepProvider.inPalmasRange('77300000'), isFalse);
      expect(SimulatedCepProvider.inPalmasRange('76999999'), isFalse);
    });

    test('base conhecida, CEP geral de Palmas sem rua, de fora e o modo "fora"', () async {
      final p = SimulatedCepProvider();
      expect((await p.lookup('77001002')).street, 'Praça Girassóis');
      final general = await p.lookup('77100000');
      expect((general.found, general.city, general.street), (true, 'Palmas', null));
      expect((await p.lookup('01001000')).city, 'São Paulo');
      expect((await p.lookup('77060000')).found, isFalse);
      p.offline = true;
      await expectLater(p.lookup('77001002'), throwsA(isA<CepUnavailable>()));
    });
  });
}
