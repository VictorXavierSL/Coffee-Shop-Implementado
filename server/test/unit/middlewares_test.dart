import 'dart:convert';

import 'package:coffee_server/src/http/body_limit.dart';
import 'package:coffee_server/src/http/contract_version.dart';
import 'package:coffee_server/src/http/cors.dart';
import 'package:coffee_server/src/http/error_boundary.dart';
import 'package:coffee_server/src/http/json_only.dart';
import 'package:coffee_server/src/http/request_log.dart';
import 'package:shelf/shelf.dart';
import 'package:test/test.dart';

void main() {
  final uri = Uri.parse('http://localhost/v1/orders');
  Future<Map<String, dynamic>> errorOf(Response r) async => (jsonDecode(await r.readAsString()) as Map)['error'] as Map<String, dynamic>;

  test('corpo acima de 64 KB → 413', () async {
    final h = const Pipeline().addMiddleware(bodyLimit()).addHandler((_) => Response.ok(''));
    final r = await h(Request('POST', uri, body: 'x' * (64 * 1024 + 1)));
    expect(r.statusCode, 413);
    expect((await errorOf(r))['code'], 'payload_too_large');
  });

  test('corpo que não é JSON → 415', () async {
    final h = const Pipeline().addMiddleware(bodyLimit()).addMiddleware(jsonOnly()).addHandler((_) => Response.ok(''));
    final r = await h(Request('POST', uri, body: 'a=1', headers: {'content-type': 'text/plain'}));
    expect(r.statusCode, 415);
  });

  test('exceção → 500 sem detalhes; detalhe só no log', () async {
    final log = <String>[];
    final h = const Pipeline()
        .addMiddleware(errorBoundary(out: log.add))
        .addHandler((_) => throw StateError('SELECT * FROM users falhou'));
    final r = await h(Request('GET', uri));
    expect(r.statusCode, 500);
    final body = await r.readAsString();
    expect(body, isNot(contains('SELECT')));
    expect(log.single, contains('SELECT'));
  });

  test('X-Contract-Version em toda resposta', () async {
    final h = const Pipeline().addMiddleware(contractVersion()).addHandler((_) => Response.notFound(''));
    expect((await h(Request('GET', uri))).headers['x-contract-version'], '1.3.0');
  });

  test('CORS para localhost e a rede local; internet recusada', () async {
    final h = const Pipeline().addMiddleware(cors()).addHandler((_) => Response.ok(''));
    final ok = await h(Request('OPTIONS', uri, headers: {'origin': 'http://localhost:5173'}));
    expect(ok.statusCode, 204);
    expect(ok.headers['access-control-allow-origin'], 'http://localhost:5173');
    expect(ok.headers['access-control-allow-headers'], contains('Idempotency-Key'));
    for (final origin in ['http://192.168.0.15:5000', 'http://10.0.0.7:8081', 'http://172.20.1.2', 'http://127.0.0.1:5000']) {
      final r = await h(Request('OPTIONS', uri, headers: {'origin': origin}));
      expect(r.headers['access-control-allow-origin'], origin, reason: origin);
    }
    for (final origin in ['https://evil.example', 'http://8.8.8.8', 'http://172.32.0.1', 'http://192.168.0.1.evil.example', 'http://localhost.evil.example']) {
      final r = await h(Request('GET', uri, headers: {'origin': origin}));
      expect(r.headers['access-control-allow-origin'], isNull, reason: origin);
    }
  });

  test('credenciais (cookie cs_remember) só para as origens permitidas (005 T012)', () async {
    final h = const Pipeline().addMiddleware(cors()).addHandler((_) => Response.ok(''));
    final ok = await h(Request('POST', uri, headers: {'origin': 'http://localhost:5000'}));
    expect(ok.headers['access-control-allow-credentials'], 'true');
    final evil = await h(Request('POST', uri, headers: {'origin': 'https://evil.example'}));
    expect(evil.headers['access-control-allow-credentials'], isNull);
    expect(evil.headers['access-control-allow-origin'], isNull);
  });

  test('log nunca tem senha, código, senha nova nem lembrete (005 T014)', () async {
    final lines = <String>[];
    final h = const Pipeline().addMiddleware(requestLog(out: lines.add)).addHandler((_) => Response.ok(''));
    await h(Request('POST', Uri.parse('http://localhost/v1/auth/password/reset'),
        body: '{"identifier":"ana","code":"482913","newPassword":"segredo99"}'));
    await h(Request('POST', Uri.parse('http://localhost/v1/auth/resume'),
        headers: {'cookie': 'cs_remember=lembrete-secreto-123'}, body: '{"rememberToken":"lembrete-secreto-456"}'));
    await h(Request('GET', Uri.parse('http://localhost/v1/demo/inbox?to=ana')));
    final all = lines.join('\n');
    for (final secret in ['482913', 'segredo99', 'lembrete-secreto-123', 'lembrete-secreto-456']) {
      expect(all, isNot(contains(secret)), reason: secret);
    }
  });

  test('log neutraliza quebras de linha e não registra o corpo', () async {
    final lines = <String>[];
    final h = const Pipeline().addMiddleware(requestLog(out: lines.add)).addHandler((_) => Response.ok(''));
    await h(Request('POST', Uri.parse('http://localhost/v1/a%0D%0Ab'), body: '{"password":"123456"}'));
    expect(lines.single, isNot(contains('\n')));
    expect(lines.single, isNot(contains('123456')));
  });
}
