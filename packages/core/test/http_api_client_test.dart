import 'dart:async';
import 'dart:convert';

import 'package:core/core.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

void main() {
  HttpApiClient clientWith(MockClientHandler handler, {Duration timeout = const Duration(seconds: 10)}) =>
      HttpApiClient('http://localhost:8080/v1/', client: MockClient(handler), timeout: timeout);

  test('sucesso: URL com /v1 e query codificada, cabeçalhos e corpo JSON', () async {
    late http.Request seen;
    final api = clientWith((r) async {
      seen = r;
      return http.Response(jsonEncode({'items': []}), 200,
          headers: {'content-type': 'application/json', 'X-Contract-Version': '1.0.0'});
    });
    final r = await api.send(const ApiRequest(
      method: HttpMethod.post,
      path: '/orders',
      query: {'q': 'café & leite'},
      headers: {'Idempotency-Key': 'abcdefghijklmnop'},
      body: {'a': 1},
    ));
    expect(seen.url.toString(), 'http://localhost:8080/v1/orders?q=caf%C3%A9+%26+leite');
    expect(seen.headers['Idempotency-Key'], 'abcdefghijklmnop');
    expect(seen.headers['content-type'], startsWith('application/json'));
    expect(jsonDecode(seen.body), {'a': 1});
    expect(r.statusCode, 200);
    expect(r.headers['x-contract-version'], '1.0.0');
  });

  test('erro de negócio vira ApiException com código e detalhes', () async {
    final api = clientWith((_) async => http.Response(
        jsonEncode({
          'error': {'code': 'account_locked', 'message': 'Muitas tentativas.', 'details': {'retryAfterSeconds': 900}},
        }),
        429));
    final e = await api.post('/auth/login', {}).then<ApiException?>((_) => null, onError: (Object e) => e as ApiException);
    expect(e!.code, 'account_locked');
    expect(e.retryAfterSeconds, 900);
    expect(e.isBusiness, isTrue);
    expect(e.isServerDown, isFalse);
  });

  test('500 sem corpo JSON → isServerDown', () async {
    final api = clientWith((_) async => http.Response('<html>erro</html>', 502));
    final r = await api.send(const ApiRequest(method: HttpMethod.get, path: '/health'));
    expect(r.body, isNull);
    final e = ApiException.fromResponse(r);
    expect(e.isServerDown, isTrue);
  });

  test('sem internet (falha de DNS ou rede inalcançável) → no_internet, não é fora do ar', () async {
    for (final msg in ['Failed host lookup: localhost', 'Network is unreachable', 'SocketException: x (OS Error: y, errno = 11001)']) {
      final api = clientWith((_) async => throw http.ClientException(msg));
      await expectLater(api.get('/categories'),
          throwsA(isA<ApiException>().having((e) => e.isNoInternet, 'sem internet', true).having((e) => e.isServerDown, 'down', false)),
          reason: msg);
    }
  });

  test('servidor fora do ar (conexão recusada) → network_error', () async {
    final api = clientWith((_) async => throw http.ClientException('Connection refused'));
    expect(() => api.get('/categories'),
        throwsA(isA<ApiException>().having((e) => e.code, 'code', 'network_error').having((e) => e.isServerDown, 'down', true)));
  });

  test('corpo binário (foto) vai com o Content-Type da requisição', () async {
    late http.Request seen;
    final api = clientWith((r) async {
      seen = r;
      return http.Response('{}', 200, headers: {'content-type': 'application/json'});
    });
    await api.send(const ApiRequest(
        method: HttpMethod.put, path: '/me/avatar', headers: {'Content-Type': 'image/png'}, bytes: [0x89, 0x50]));
    expect(seen.headers['content-type'], 'image/png');
    expect(seen.bodyBytes, [0x89, 0x50]);
  });

  test('tempo esgotado → timeout; a resposta atrasada é ignorada', () async {
    final late = Completer<http.Response>();
    final api = clientWith((_) => late.future, timeout: const Duration(milliseconds: 50));
    await expectLater(api.get('/me'), throwsA(isA<ApiException>().having((e) => e.code, 'code', 'timeout')));
    late.complete(http.Response('{}', 200)); // chega depois: nada acontece
  });
}
