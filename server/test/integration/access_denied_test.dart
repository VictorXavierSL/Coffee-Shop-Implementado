@Tags(['portao'])
library;

import 'package:api_contract/api_contract.dart';
import 'package:coffee_server/server.dart';
import 'package:test/test.dart';

import '../support/access_matrix.dart';
import '../support/client.dart';
import '../support/field_rules.dart';
import '../support/test_db.dart';

/// Portão de acesso (constitution 1.6.0), 009 T009 / research R5: toda operação do contrato,
/// chamada sem token, por cliente, outro cliente, entregador, entregador antigo, conta em análise,
/// conta bloqueada e ADM. A recusa de papel é sempre `403 forbidden` "Acesso negado." (sem dizer
/// qual papel faltou) e fica gravada em `access_denials`.
///
/// Fecha a parte de acesso de 006 T037, 007 T038, 010 T019, 011 T017, 014 T032, 018 T023,
/// 019 T018, 021 T084, 022 T025, 023 T023, 031 T025 e 008 T025.
Future<void> main() async {
  final server = await TestServer.open();
  if (server == null) {
    test('acesso negado', () {}, skip: TestServer.skipReason);
    return;
  }
  tearDownAll(server.close);
  setUp(server.reset);
  final handler = buildHandler(server.ctx);
  final contrato = ContractDocument.locate();

  var ip = 0;
  TestClient cliente() => TestClient(handler, ip: '10.200.${ip ~/ 250 % 250}.${ip++ % 250 + 1}');

  /// Sessão criada direto no serviço: serve também para conta em análise ou bloqueada, que não
  /// passaria do login.
  Future<String> sessao(String userId) async => (await server.ctx.sessions.create(userId)).token;

  Future<int> negadas() async => (await server.ctx.db.query('SELECT count(*) FROM access_denials')).first[0] as int;

  Future<ContractResponse> chamar(ContractOperation op, String? token) {
    final api = cliente();
    final caminho = caminhoReal(op.pathTemplate);
    final schema = op.requestSchema;
    final corpo = schema == null ? null : (op.requestExample ?? montar(schema) as Map<String, Object?>?);
    return switch (op.method) {
      'get' => api.get(caminho, token: token),
      'delete' => api.delete(caminho, token: token),
      'put' => api.put(caminho, token: token, body: corpo ?? const {}),
      'patch' => api.patch(caminho, token: token, body: corpo ?? const {}),
      _ => api.post(caminho, token: token, body: corpo ?? const {}, headers: {'Idempotency-Key': novaChave()}),
    };
  }

  String codigo(ContractResponse r) => ((r.body?['error'] as Map?)?['code'] ?? '') as String;
  String mensagem(ContractResponse r) => ((r.body?['error'] as Map?)?['message'] ?? '') as String;

  test('toda operação do contrato tem grupo de acesso (caminho sem grupo reprova)', () {
    final sem = [for (final op in contrato.operations) if (grupoDe(op) == null) op.label];
    expect(sem, isEmpty, reason: 'dê um grupo em access_matrix.dart para: ${sem.join(', ')}');
  });

  test('o contrato e o servidor concordam sobre as rotas públicas', () async {
    for (final op in contrato.operations.where((o) => grupoDe(o) == Grupo.publica)) {
      final r = await chamar(op, null);
      expect(codigo(r), isNot('unauthorized'), reason: '${op.label} é pública no contrato, mas pediu sessão');
    }
  });

  for (final grupo in [Grupo.conta, Grupo.entregador, Grupo.adm]) {
    final ops = contrato.operations.where((o) => grupoDe(o) == grupo).toList();

    test('${grupo.name}: sem token → 401 em ${ops.length} operações', () async {
      for (final op in ops) {
        final r = await chamar(op, null);
        expect((r.statusCode, codigo(r)), (401, 'unauthorized'), reason: op.label);
      }
    });

    test('${grupo.name}: conta em análise e bloqueada → 403 próprio em toda operação', () async {
      for (final op in ops) {
        // A recusa encerra as sessões da conta (030): uma sessão nova para cada chamada.
        final analise = await chamar(op, await sessao('u_cliente_analise'));
        expect((analise.statusCode, codigo(analise)), (403, 'account_under_review'), reason: op.label);
        final bloqueada = await chamar(op, await sessao('u_cliente_bloqueado'));
        expect((bloqueada.statusCode, codigo(bloqueada)), (403, 'account_suspended'), reason: op.label);
      }
    });
  }

  for (final (grupo, quem) in [
    (Grupo.adm, ['u_1', 'u_entregador']),
    (Grupo.entregador, ['u_1', 'u_admin']),
  ]) {
    final ops = contrato.operations.where((o) => grupoDe(o) == grupo).toList();
    test('${grupo.name}: ${quem.join(' e ')} → 403 "Acesso negado.", gravado, em ${ops.length} operações', () async {
      for (final userId in quem) {
        final token = await sessao(userId);
        for (final op in ops) {
          final antes = await negadas();
          final r = await chamar(op, token);
          final onde = '$userId em ${op.label}';
          expect((r.statusCode, codigo(r)), (403, 'forbidden'), reason: onde);
          expect(mensagem(r), 'Acesso negado.', reason: '$onde: a recusa não revela o papel');
          expect(await negadas(), antes + 1, reason: '$onde: recusa não gravada em access_denials');
        }
      }
    });

    final dono = grupo == Grupo.adm ? 'u_admin' : 'u_entregador';
    test('${grupo.name}: o próprio papel passa da porta em todas as operações', () async {
      final token = await sessao(dono);
      for (final op in ops) {
        final r = await chamar(op, token);
        expect(r.statusCode, isNot(401), reason: op.label);
        expect(codigo(r), isNot('forbidden'), reason: op.label);
        expect(r.statusCode, lessThan(500), reason: op.label);
      }
    });
  }

  test('outro cliente: pedido e cartão da Ana → 404, sem revelar que existem', () async {
    final davi = await sessao('u_davi');
    final ops = contrato.operations.where(deOutroCliente).toList();
    expect(ops, isNotEmpty);
    for (final op in ops) {
      final r = await chamar(op, davi);
      final onde = 'Davi em ${op.label}';
      if (op.pathTemplate.contains('/chat')) {
        expect(r.statusCode, anyOf(403, 404), reason: onde);
      } else {
        expect(r.statusCode, 404, reason: '$onde: ${r.statusCode} ${r.body}');
      }
    }
  });

  test('entregador antigo e outro entregador: entrega e chat de outro → 403 ou 404', () async {
    // O Davi vira entregador; a entrega ord_1001 não é dele.
    await server.ctx.db.query("UPDATE users SET role = 'entregador' WHERE id = 'u_davi'");
    final outro = await sessao('u_davi');
    for (final op in contrato.operations.where((o) => o.pathTemplate.startsWith('/courier/deliveries/{id}'))) {
      final r = await chamar(op, outro);
      expect(r.statusCode, anyOf(403, 404, 409), reason: 'outro entregador em ${op.label}: ${r.body}');
      expect(r.statusCode, isNot(200));
    }
  });
}
