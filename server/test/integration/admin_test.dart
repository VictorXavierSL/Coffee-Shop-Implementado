import 'package:coffee_server/server.dart';
import 'package:postgres/postgres.dart' show ServerException;
import 'package:shelf/shelf.dart' show Request;
import 'package:test/test.dart';

import '../support/client.dart';
import '../support/test_db.dart';

/// Painel de ADM, base (024): registro só de acréscimo (regra 8), senha de novo (FR-008) e o portão
/// das rotas de demonstração.
Future<void> main() async {
  final server = await TestServer.open();
  if (server == null) {
    test('adm base', () {}, skip: TestServer.skipReason);
    return;
  }
  tearDownAll(server.close);
  setUp(server.reset);
  final api = TestClient(buildHandler(server.ctx));

  Future<String> adminToken() => api.login(SeedBase.adminEmail);

  Future<String> oneEntry() async {
    final token = await adminToken();
    final ana = await api.login();
    final order = await api.post('/orders', token: ana, body: deliverBody(), headers: {'Idempotency-Key': 'adm_key_00000000001'});
    final id = order.body!['id'] as String;
    expect((await api.post('/demo/orders/$id/advance', token: token)).statusCode, 200);
    final rows = await server.ctx.db.query('SELECT id FROM audit_log');
    expect(rows, hasLength(1));
    return rows.first[0] as String;
  }

  test('regra 8: UPDATE e DELETE direto no audit_log falham', () async {
    final id = await oneEntry();
    await expectLater(
      server.ctx.db.query("UPDATE audit_log SET action = 'demo.outra' WHERE id = @id", {'id': id}),
      throwsA(isA<ServerException>()),
    );
    await expectLater(
      server.ctx.db.query('DELETE FROM audit_log WHERE id = @id', {'id': id}),
      throwsA(isA<ServerException>()),
    );
    expect((await server.ctx.db.query('SELECT action FROM audit_log')).first[0], 'demo.advance');
  });

  test('a linha sobrevive à exclusão da conta do ADM, com o nome de usuário copiado', () async {
    await oneEntry();
    await server.ctx.db.query("DELETE FROM sessions WHERE user_id = 'u_admin'");
    await server.ctx.db.query("DELETE FROM legal_acceptances WHERE user_id = 'u_admin'");
    await server.ctx.db.query("DELETE FROM users WHERE id = 'u_admin'");
    final row = await server.ctx.db.query('SELECT admin_id, admin_username FROM audit_log');
    expect((row.first[0], row.first[1]), (null, 'admin'));
  });

  test('redact tira senha, token, número e CVV em qualquer nível', () {
    final out = AuditLog.redact({
      'name': 'x',
      'password': 'p',
      'card': {'number': '4242', 'cvv': '123', 'last4': '4242'},
      'list': [
        {'token': 't', 'ok': 1},
      ],
    });
    expect(out, {
      'name': 'x',
      'card': {'last4': '4242'},
      'list': [
        {'ok': 1},
      ],
    });
  });

  test('FR-008: senha de novo pelo cabeçalho; 5 erros → 429', () async {
    final guard = AdminGuard(server.ctx);
    final token = await adminToken();
    final userId = (await server.ctx.sessions.resolve(token))!;
    Future<int?> attempt(String? password) async {
      final request = Request('POST', Uri.parse('http://x/v1/admin/x'),
          headers: {if (password != null) 'x-admin-password': password}, context: {'userId': userId});
      return (await guard.reauth(request))?.statusCode;
    }

    expect(await attempt(null), 403);
    expect(await attempt(SeedBase.demoPassword), isNull);
    for (var i = 0; i < 4; i++) {
      expect(await attempt('errada$i'), 403);
    }
    expect(await attempt('errada5'), 429);
    expect(await attempt(SeedBase.demoPassword), 429, reason: 'bloqueado mesmo com a senha certa');
  });

  test('reset pela sessão do ADM → 204 e entra no registro', () async {
    final r = await api.post('/demo/reset', token: await adminToken());
    expect(r.statusCode, 204);
    final rows = await server.ctx.db.query('SELECT action, admin_username FROM audit_log');
    expect((rows.single[0], rows.single[1]), ('demo.reset', 'admin'));
  });

  test('cliente nas rotas de ADM: a tentativa fica em access_denials, sem o token', () async {
    final ana = await api.login();
    expect((await api.get('/admin/dashboard', token: ana)).statusCode, 403);
    final rows = await server.ctx.db.query('SELECT user_id, role, method, path FROM access_denials');
    expect([rows.single[0], rows.single[1], rows.single[2], rows.single[3]], ['u_1', 'cliente', 'GET', '/v1/admin/dashboard']);
  });
}
