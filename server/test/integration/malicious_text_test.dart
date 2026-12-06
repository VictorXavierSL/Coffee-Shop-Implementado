@Tags(['portao'])
library;

import 'dart:convert';

import 'package:api_contract/api_contract.dart';
import 'package:coffee_server/server.dart';
import 'package:test/test.dart';

import '../support/client.dart';
import '../support/field_rules.dart';
import '../support/test_db.dart';

/// Portão de texto (constitution 1.5.0), 009 T008 / research R4: todo campo de texto do
/// `openapi.yaml`, cada um com a sua regra, recebe todos os textos maliciosos. Nenhum vira 500,
/// nenhum vaza SQL ou pilha, nenhum é devolvido na mensagem de erro nem escapado como HTML no
/// dado guardado; o log não leva o texto cru; nenhuma tabela perde linhas.
///
/// Fecha 005 T068 e as partes de texto de 006 T037, 007 T038, 010 T019, 011 T017, 014 T032,
/// 018 T023, 019 T018, 021 T084, 022 T025, 023 T023 e 031 T025.
Future<void> main() async {
  final server = await TestServer.open();
  if (server == null) {
    test('textos maliciosos', () {}, skip: TestServer.skipReason);
    return;
  }
  tearDownAll(server.close);
  setUp(server.reset);
  final handler = buildHandler(server.ctx);
  final contrato = ContractDocument.locate();
  final campos = camposDeTexto(contrato);
  final leak = RegExp(r'(select\s|insert\s|\bfrom\s|stack|exception|\.dart|postgres|sqlstate)', caseSensitive: false);

  /// Tabelas que um texto malicioso jamais pode esvaziar ou encolher.
  const sentinelas = ['users', 'products', 'categories', 'coupons', 'promotions', 'orders', 'product_reviews', 'saved_cards'];
  Future<Map<String, int>> contar() async => {
        for (final t in sentinelas) t: (await server.ctx.db.query('SELECT count(*) FROM $t')).first[0] as int,
      };

  var ip = 0;
  TestClient novoCliente() => TestClient(handler, ip: '10.${20 + ip ~/ 62500}.${ip ~/ 250 % 250}.${ip++ % 250 + 1}');

  Future<String> entrar(String? quem) async {
    final email = switch (quem) {
      'admin' => SeedBase.adminEmail,
      'entregador' => SeedBase.courierEmail,
      _ => SeedBase.demoEmail,
    };
    return novoCliente().login(email, SeedBase.demoPassword);
  }

  test('todo campo de texto do contrato tem regra (campo novo sem regra reprova)', () {
    final semRegra = [for (final c in campos) if (c.regra == null) c.chave];
    expect(semRegra, isEmpty, reason: 'dê uma regra em field_rules.dart para: ${semRegra.join(', ')}');
    expect(campos.length, greaterThan(150));
  });

  // Uma rodada por operação: o servidor volta ao seed antes de cada uma.
  final porOperacao = <ContractOperation, List<Campo>>{};
  for (final c in campos) {
    if (c.regra != null) porOperacao.putIfAbsent(c.op, () => []).add(c);
  }

  for (final MapEntry(key: op, value: lista) in porOperacao.entries) {
    test('${op.label}: ${lista.map((c) => c.caminho).join(', ')}', () async {
      final antes = await contar();
      final quem = papel(op);
      final token = quem == null ? null : await entrar(quem);
      final caminho = caminhoReal(op.pathTemplate);

      for (final campo in lista) {
        for (final (i, texto) in maliciousTexts.indexed) {
          final onde = '${campo.chave}, texto ${i + 1}';
          final api = novoCliente();
          late final ContractResponse r;
          if (campo.local == 'query') {
            r = await (op.method == 'get'
                ? api.get(caminho, token: token, query: {campo.caminho: texto})
                : api.post('$caminho?${campo.caminho}=${Uri.encodeQueryComponent(texto)}', token: token));
          } else {
            final schema = op.requestSchema!;
            final corpo = <String, Object?>{...?(op.requestExample ?? montar(schema) as Map<String, Object?>?)};
            colocar(corpo, schema, campo.caminho, texto);
            r = switch (op.method) {
              'put' => await api.put(caminho, token: token, body: corpo),
              'patch' => await api.patch(caminho, token: token, body: corpo),
              _ => await api.post(caminho, token: token, body: corpo, headers: {'Idempotency-Key': novaChave()}),
            };
          }

          // Toda regra: nunca 500, nada vazado, o texto não volta na mensagem de erro.
          expect(r.statusCode, lessThan(500), reason: onde);
          final mensagem = (r.body?['error'] as Map?)?['message'] as String? ?? '';
          expect(leak.hasMatch(mensagem), isFalse, reason: '$onde: $mensagem');
          if (texto.length > 1) expect(mensagem, isNot(contains(texto)), reason: '$onde: texto devolvido');
          final ok = r.statusCode >= 200 && r.statusCode < 300;

          switch (campo.regra!) {
            case Regra.recusa:
              if (!campo.aceitos.contains(texto)) {
                expect(ok, isFalse, reason: '$onde: formato fechado aceitou o texto (${r.statusCode})');
              }
            case Regra.guardaLiteral || Regra.neutraliza:
              if (ok) {
                final json = jsonEncode(r.body);
                expect(json, isNot(contains('&lt;')), reason: '$onde: guardado escapado como HTML');
                if (campo.maxLength != null && texto.length > campo.maxLength!) {
                  fail('$onde: aceitou ${texto.length} caracteres (máximo ${campo.maxLength})');
                }
              }
            case Regra.buscaLiteral:
              expect(r.statusCode, anyOf(200, 400, 404), reason: onde);
              // O curinga é texto: só voltam linhas que têm o caractere de verdade (ex.: `cliente_analise`).
              if (r.statusCode == 200 && (texto == '%' || texto == '_') && r.body?['items'] is List) {
                for (final item in r.body!['items'] as List) {
                  expect(jsonEncode(item), contains(texto), reason: '$onde: curinga trouxe linha sem o caractere');
                }
              }
          }
        }
      }

      final depois = await contar();
      for (final t in sentinelas) {
        expect(depois[t], greaterThanOrEqualTo(antes[t]!), reason: '${op.label}: a tabela $t perdeu linhas');
      }
      final cru = server.logLines.where((l) => l.contains('<script>') || l.contains('<!ENTITY') || l.contains('DROP TABLE'));
      expect(cru, isEmpty, reason: '${op.label}: log com o texto cru');
    });
  }

  group('arquivos e dados sensíveis', () {
    const marcado = '<b>Rua & "Sol"</b> <script>x</script>';

    Future<String> pedidoComEndereco(String token) async {
      final api = novoCliente();
      final r = await api.post('/orders', token: token, headers: {'Idempotency-Key': novaChave()}, body: {
        'deliveryType': 'deliver',
        'paymentMethod': 'credit',
        'address': {'title': 'Casa <i>', 'line': marcado},
        'items': [
          {'productId': 'p_caffe_mocha', 'size': 'M', 'quantity': 1},
        ],
        'card': {'savedCardId': 'card_ana', 'cvv': '123'},
      });
      expect(r.statusCode, 201, reason: '${r.body}');
      expect((r.body!['address'] as Map)['line'], marcado, reason: 'guardado igual, como texto');
      return r.body!['id'] as String;
    }

    test('nota fiscal (018): o XML escapa o texto, sem marcação nem entidade', () async {
      final token = await entrar('ana');
      final id = await pedidoComEndereco(token);
      final xml = await novoCliente().get('/orders/$id/invoice/xml', token: token);
      expect(xml.statusCode, 200);
      final texto = utf8.decode(xml.bytes!);
      expect(texto, isNot(contains('<b>')));
      expect(texto, isNot(contains('<script>')));
      expect(texto, isNot(contains('<!ENTITY')));
      final pdf = await novoCliente().get('/orders/$id/invoice/pdf', token: token);
      expect(pdf.statusCode, 200);
      expect(ascii.decode(pdf.bytes!.take(4).toList()), '%PDF');
      final comprovante = await novoCliente().get('/orders/$id/receipt', token: token);
      expect(comprovante.statusCode, 200);
    });

    test('dados exportados (021-B): JSON válido com o texto igual', () async {
      final token = await entrar('ana');
      final rv = await novoCliente()
          .put('/me/reviews/products/p_caffe_mocha', token: token, body: {'rating': 5, 'comment': marcado});
      expect(rv.statusCode, anyOf(200, 201), reason: '${rv.body}');
      final r = await novoCliente().post('/me/data-export', token: token, body: {'password': SeedBase.demoPassword});
      expect(r.statusCode, 200);
      final bruto = r.bytes == null ? jsonEncode(r.body) : utf8.decode(r.bytes!);
      final dados = jsonDecode(bruto) as Map<String, dynamic>;
      final comentarios = [for (final a in dados['avaliacoes'] as List) (a as Map).values.whereType<String>()].expand((x) => x);
      expect(comentarios, contains(marcado), reason: 'o comentário sai igual no arquivo, escapado só pelo JSON');
    });

    test('texto livre volta igual: observação da bebida e comentário da avaliação', () async {
      final token = await entrar('ana');
      final api = novoCliente();
      const nota = '<script>alert(1)</script>';
      final cart = await api.post('/me/cart/items', token: token, body: {
        'productId': 'p_caffe_mocha',
        'size': 'M',
        'quantity': 1,
        'customization': {'note': nota},
      });
      expect(cart.statusCode, anyOf(200, 201));
      final linhas = (await api.get('/me/cart', token: token)).body!['lines'] as List;
      expect(linhas.map((l) => ((l as Map)['customization'] as Map?)?['note']), contains(nota));

      const comentario = "' OR '1'='1 <img src=x onerror=alert(1)>";
      final rv = await api.put('/me/reviews/products/p_caffe_mocha', token: token, body: {'rating': 4, 'comment': comentario});
      expect(rv.statusCode, anyOf(200, 201));
      final lista = (await api.get('/products/p_caffe_mocha/reviews', token: token)).body!['items'] as List;
      expect(lista.map((x) => (x as Map)['comment']), contains(comentario));
    });

    test('cartão (011): número completo e CVV fora do banco e dos logs', () async {
      final token = await entrar('ana');
      const numero = '5555555555554444';
      const cvv = '987';
      final r = await novoCliente().post('/me/cards', token: token,
          body: {'number': numero, 'holderName': 'ANA SOUZA', 'expiry': '12/31', 'cvv': cvv});
      expect(r.statusCode, 201);
      final tabelas = await server.ctx.db
          .query("SELECT table_name FROM information_schema.tables WHERE table_schema = 'public' AND table_type = 'BASE TABLE'");
      for (final t in tabelas) {
        final nome = t[0] as String;
        final achou = await server.ctx.db.query(
            'SELECT count(*) FROM "$nome" x WHERE row_to_json(x)::text LIKE @n', {'n': '%$numero%'});
        expect(achou.first[0], 0, reason: 'número completo do cartão na tabela $nome');
      }
      final cartoes = await server.ctx.db.query('SELECT row_to_json(c)::text FROM saved_cards c');
      for (final c in cartoes) {
        expect(c[0] as String, isNot(contains('"cvv"')), reason: 'CVV guardado');
      }
      expect(server.logLines.where((l) => l.contains(numero) || l.contains('"cvv":"$cvv"')), isEmpty);
    });
  });

  test('a tabela de contas continua inteira depois da bateria', () async {
    final api = novoCliente();
    for (final text in maliciousTexts) {
      await api.post('/auth/login', body: {'identifier': text, 'password': text});
    }
    expect((await novoCliente().post('/auth/login', body: {'identifier': 'ana', 'password': SeedBase.demoPassword})).statusCode, 200);
  });
}
