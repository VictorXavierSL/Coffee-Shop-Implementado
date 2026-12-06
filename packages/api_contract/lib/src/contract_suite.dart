import 'dart:convert';
import 'dart:math';

import 'package:test/test.dart';

import 'contract.dart';
import 'response_validator.dart';

/// Conta de demonstração do seed (001 data-model).
const demoEmail = 'ana@coffee.dev';
const demoPassword = '123456';
const demoUsername = 'ana';

/// Conta ADM de demonstração (024 FR-009, A-2).
const adminEmail = 'admin@coffee.dev';
const adminUsername = 'admin';

/// Requisição da bateria, sem depender do app (Flutter) nem do servidor.
class ContractRequest {
  ContractRequest({
    required this.method,
    required this.path,
    this.query = const {},
    this.headers = const {},
    this.body,
    this.rawBody,
  });

  /// `GET`, `POST`, `PUT` ou `DELETE`.
  final String method;

  /// Caminho sem o prefixo `/v1` (ex.: `/orders/quote`).
  final String path;
  final Map<String, String> query;
  final Map<String, String> headers;
  final Map<String, dynamic>? body;

  /// Corpo binário (foto de perfil, 005). Com ele, `body` é ignorado e o `Content-Type` vem de
  /// [headers].
  final List<int>? rawBody;
}

/// Resposta vista pela bateria. Cabeçalhos com o nome em minúsculas.
class ContractResponse {
  ContractResponse(this.statusCode, this.body, [this.headers = const {}, this.bytes]);

  final int statusCode;
  final Map<String, dynamic>? body;
  final Map<String, String> headers;

  /// Corpo bruto quando a resposta não é JSON (ex.: `GET /avatars/{id}`).
  final List<int>? bytes;
}

/// Quem atende a bateria: um adaptador para o simulador, o HttpApiClient ou o handler do servidor.
typedef ContractCaller = Future<ContractResponse> Function(ContractRequest request);

/// Alvo da bateria: o simulador em memória ou o servidor real.
class ContractTarget {
  ContractTarget({
    required this.makeClient,
    this.advanceClock,
    this.demoKey,
    this.makeDemoOffClient,
    this.otherUserToken,
    this.prepare,
    this.runJobs,
    this.setRole,
    this.deniedCount,
    this.setStatus,
  });

  /// Cliente "cru" (sem sessão salva): a bateria manda o `Authorization` ela mesma.
  final ContractCaller Function() makeClient;

  /// Avança o relógio do alvo (token expirado, fim do bloqueio). `null` = pula esses casos.
  final void Function(Duration)? advanceClock;

  /// Chave aceita pelo `POST /demo/reset` no modo de demonstração. `null` = pula.
  final String? demoKey;

  /// Cliente com o modo de demonstração desligado. `null` = pula.
  final ContractCaller Function()? makeDemoOffClient;

  /// Token de outro cliente (pedido de outro cliente → 404). `null` = pula.
  final Future<String> Function()? otherUserToken;

  /// Roda antes de cada teste (ex.: restaurar o seed do servidor).
  final Future<void> Function()? prepare;

  /// Roda uma vez as tarefas de fundo do alvo (015: o `PixSettler`, que liquida e expira o Pix).
  /// `null` = pula os casos que dependem delas.
  final Future<void> Function()? runJobs;

  /// Troca o papel de uma conta pelo e-mail (024: a 026 ainda não existe). `null` = pula.
  final Future<void> Function(String email, String role)? setRole;

  /// Quantas tentativas negadas de ADM o alvo registrou (024 FR-007). `null` = pula.
  final Future<int> Function()? deniedCount;

  /// Troca a situação de uma conta pelo e-mail (030: as ações da 026 vêm no bloco B): `active`,
  /// `under_review` ou `suspended` com o motivo. `null` = pula.
  final Future<void> Function(String email, String status, {String? reason})? setStatus;
}

/// Textos maliciosos do portão de segurança de texto (constitution 1.5.0; 001 research R8).
final maliciousTexts = <String>[
  "' OR '1'='1",
  '<script>alert(1)</script>',
  'linha1\r\nlinha2',
  'ctrl\u0000\u0007\u001b',
  'x' * 10000,
  '%',
  '_',
  // 009 T008 (R4): XML com entidade externa, link de script, inversão de direção, invisíveis,
  // template, caminho de arquivo e SQL que apaga tabela.
  '<?xml version="1.0"?><!DOCTYPE a [<!ENTITY e SYSTEM "file:///etc/passwd">]><a>&e;</a>',
  'javascript:alert(1)',
  '${String.fromCharCode(0x202E)}olleh',
  'a${String.fromCharCode(0x200B)}b${String.fromCharCode(0xFEFF)}c',
  r'{{7*7}}${7*7}',
  '../../etc/passwd',
  '"; DROP TABLE users; --',
];

/// Nada de SQL, tabela, pilha ou caminho de arquivo nas mensagens (FR-015).
final _leak = RegExp(
  r'(select\s|insert\s|update\s|delete\s|\bfrom\s|\btable\b|stack|exception|\.dart|postgres|syntax|sqlstate)',
  caseSensitive: false,
);

/// A bateria única do contrato (1.3.0; spec 001, FR-009): chama as rotas, casos de
/// sucesso e cada erro previsto, e confere cada resposta com o [ResponseValidator].
void runContractSuite(ContractTarget target) {
  final contract = ContractDocument.locate();
  final validator = ResponseValidator(contract);
  late ContractCaller api;
  final random = Random();

  String? adminToken;

  setUp(() async {
    await target.prepare?.call();
    api = target.makeClient();
    adminToken = null;
  });

  /// Envia, valida contra o contrato e devolve a resposta.
  Future<ContractResponse> call(
    String method,
    String path, {
    Map<String, dynamic>? body,
    String? token,
    Map<String, String> headers = const {},
    Map<String, String> query = const {},
    ContractCaller? client,
  }) async {
    final response = await (client ?? api)(ContractRequest(
      method: method,
      path: path,
      query: query,
      body: body,
      headers: {
        ...headers,
        if (token != null) 'Authorization': 'Bearer $token',
      },
    ));
    final problems = validator.validate(
      method: method,
      path: path,
      status: response.statusCode,
      body: response.body,
    );
    expect(problems, isEmpty, reason: 'divergência do contrato');
    final message = (response.body?['error'] as Map?)?['message'];
    if (message is String) {
      expect(_leak.hasMatch(message), isFalse, reason: 'mensagem com detalhe interno: $message');
    }
    expect(response.statusCode, isNot(500), reason: '$method $path');
    return response;
  }

  String code(ContractResponse r) => ((r.body?['error'] as Map?)?['code'] ?? '') as String;
  String key() => 'k${random.nextInt(1 << 32)}_${DateTime.now().microsecondsSinceEpoch}';
  String unknownEmail() => 'ninguem${random.nextInt(1 << 32)}@coffee.dev';

  Future<String> login([String email = demoEmail, String password = demoPassword]) async {
    final r = await call('POST', '/auth/login', body: {'email': email, 'password': password});
    expect(r.statusCode, 200);
    return r.body!['token'] as String;
  }

  /// Sessão da conta ADM (024): as rotas /demo/* passam a exigir o papel.
  Future<String> admin() async => adminToken ??= await login(adminEmail);

  Map<String, dynamic> deliverOrder({String product = 'p_caffe_mocha', int quantity = 1, String payment = 'pix'}) => {
        'deliveryType': 'deliver',
        'paymentMethod': payment,
        'address': {'title': 'Casa', 'line': 'Quadra 104 Norte, Alameda 5, Lote 10, Palmas-TO'},
        'items': [
          {'productId': product, 'size': 'M', 'quantity': quantity},
        ],
      };

  Future<ContractResponse> placeOrder(String token, Map<String, dynamic> body, [String? idempotencyKey]) => call(
        'POST',
        '/orders',
        token: token,
        body: body,
        headers: {'Idempotency-Key': idempotencyKey ?? key()},
      );

  group('servidor', () {
    test('GET /health → 200 com a versão do contrato', () async {
      final r = await call('GET', '/health');
      expect(r.statusCode, 200);
      expect(r.body!['contractVersion'], contract.version);
    });
  });

  group('autenticação', () {
    test('login certo → sessão com validade futura', () async {
      final r = await call('POST', '/auth/login',
          body: {'email': demoEmail, 'password': demoPassword});
      expect(r.statusCode, 200);
      expect((r.body!['user'] as Map)['username'], demoUsername);
      expect((r.body!['user'] as Map).containsKey('passwordHash'), isFalse);
      expect((r.body!['user'] as Map).containsKey('password'), isFalse);
      expect(DateTime.parse(r.body!['expiresAt'] as String).isAfter(DateTime.now().toUtc()), isTrue);
    });

    test('senha errada → 401 invalid_credentials', () async {
      final r = await call('POST', '/auth/login',
          body: {'email': demoEmail, 'password': 'errada1'});
      expect((r.statusCode, code(r)), (401, 'invalid_credentials'));
    });

    test('e-mail fora do formato → 400 com details.fields', () async {
      final r = await call('POST', '/auth/login', body: {'email': 'ana', 'password': '123456'});
      expect((r.statusCode, code(r)), (400, 'validation_error'));
      final fields = ((r.body!['error'] as Map)['details'] as Map)['fields'] as List;
      expect(fields.map((f) => (f as Map)['field']), contains('email'));
    });

    test('tipo errado → 400, nunca erro interno', () async {
      final r = await call('POST', '/auth/login', body: {'email': 42, 'password': true});
      expect((r.statusCode, code(r)), (400, 'validation_error'));
    });

    test('GET /me com token → 200', () async {
      final token = await login();
      final r = await call('GET', '/me', token: token);
      expect(r.statusCode, 200);
      expect(r.body!['email'], demoEmail);
    });

    test('logout → 204 e o token deixa de valer', () async {
      final token = await login();
      expect((await call('POST', '/auth/logout', token: token)).statusCode, 204);
      final r = await call('GET', '/me', token: token);
      expect((r.statusCode, code(r)), (401, 'unauthorized'));
    });
  });

  group('acesso negado (portão 1.6.0)', () {
    test('sem token → 401', () async {
      final r = await call('GET', '/products');
      expect((r.statusCode, code(r)), (401, 'unauthorized'));
    });

    test('token inválido → 401', () async {
      final r = await call('GET', '/me', token: 'inventado');
      expect((r.statusCode, code(r)), (401, 'unauthorized'));
    });

    test('token expirado → 401', () async {
      final token = await login();
      target.advanceClock!(const Duration(hours: 24, seconds: 1));
      final r = await call('GET', '/me', token: token);
      expect((r.statusCode, code(r)), (401, 'unauthorized'));
    }, skip: target.advanceClock == null ? 'sem relógio controlável' : false);

    test('pedido de outro cliente → 404 e o status não muda', () async {
      final token = await login();
      final created = await placeOrder(token, deliverOrder());
      final id = created.body!['id'] as String;
      final other = await target.otherUserToken!();

      final read = await call('GET', '/orders/$id', token: other);
      expect((read.statusCode, code(read)), (404, 'order_not_found'));
      // 1.6.0 (024 FR-013): só o ADM chama /demo/*; o cliente recebe a recusa genérica.
      final advance = await call('POST', '/demo/orders/$id/advance', token: other);
      expect((advance.statusCode, code(advance)), (403, 'forbidden'));

      final mine = await call('GET', '/orders/$id', token: token);
      expect(mine.body!['status'], 'placed');
    }, skip: target.otherUserToken == null ? 'sem segundo cliente' : false);

    test('demo/reset sem chave ou com chave errada → 403 demo_disabled', () async {
      final none = await call('POST', '/demo/reset');
      expect((none.statusCode, code(none)), (403, 'demo_disabled'));
      final wrong = await call('POST', '/demo/reset', headers: {'X-Demo-Key': 'errada'});
      expect((wrong.statusCode, code(wrong)), (403, 'demo_disabled'));
    });

    test('demo/reset com a chave certa → 204', () async {
      final r = await call('POST', '/demo/reset', headers: {'X-Demo-Key': target.demoKey!});
      expect(r.statusCode, 204);
    }, skip: target.demoKey == null ? 'sem chave de demonstração' : false);

    test('modo de demonstração desligado → 403 no reset (mesmo com a chave) e no avanço', () async {
      final token = await login();
      final id = (await placeOrder(token, deliverOrder())).body!['id'] as String;
      final off = target.makeDemoOffClient!();
      final r = await call('POST', '/demo/reset',
          headers: {'X-Demo-Key': target.demoKey ?? 'qualquer'}, client: off);
      expect((r.statusCode, code(r)), (403, 'demo_disabled'));
      final adv = await call('POST', '/demo/orders/$id/advance', token: await admin(), client: off);
      expect((adv.statusCode, code(adv)), (403, 'demo_disabled'));
    }, skip: target.makeDemoOffClient == null ? 'sem alvo com o modo desligado' : false);
  });

  group('limite de tentativas', () {
    test('5 senhas erradas → 429 com retryAfterSeconds; a certa também é recusada; libera em 15 min',
        () async {
      for (var i = 1; i <= 4; i++) {
        final r = await call('POST', '/auth/login',
            body: {'email': demoEmail, 'password': 'errada$i'});
        expect((r.statusCode, code(r)), (401, 'invalid_credentials'), reason: 'tentativa $i');
      }
      final fifth = await call('POST', '/auth/login',
          body: {'email': demoEmail, 'password': 'errada5'});
      expect((fifth.statusCode, code(fifth)), (429, 'account_locked'));
      final retry = ((fifth.body!['error'] as Map)['details'] as Map)['retryAfterSeconds'] as int;
      expect(retry, inInclusiveRange(1, 900));

      final right = await call('POST', '/auth/login',
          body: {'email': demoEmail, 'password': demoPassword});
      expect((right.statusCode, code(right)), (429, 'account_locked'));

      target.advanceClock!(const Duration(minutes: 15, seconds: 1));
      await login();
    }, skip: target.advanceClock == null ? 'sem relógio controlável (bloquearia a conta de demonstração)' : false);

    test('e-mail inexistente: 401 nas 4 primeiras e 429 na 5ª, igual a uma conta real', () async {
      final email = unknownEmail();
      for (var i = 1; i <= 4; i++) {
        final r = await call('POST', '/auth/login', body: {'email': email, 'password': 'errada$i'});
        expect((r.statusCode, code(r)), (401, 'invalid_credentials'), reason: 'tentativa $i');
      }
      final fifth = await call('POST', '/auth/login', body: {'email': email, 'password': 'errada5'});
      expect((fifth.statusCode, code(fifth)), (429, 'account_locked'));
    });
  });

  group('catálogo', () {
    late String token;
    setUp(() async => token = await login());

    test('GET /categories e /promotions → 200', () async {
      expect((await call('GET', '/categories', token: token)).statusCode, 200);
      expect((await call('GET', '/promotions', token: token)).statusCode, 200);
    });

    test('GET /products filtra por categoria e busca', () async {
      final lattes = await call('GET', '/products', token: token, query: {'categoryId': 'latte'});
      final items = (lattes.body!['items'] as List).cast<Map>();
      expect(items, isNotEmpty);
      expect(items.every((p) => p['categoryId'] == 'latte'), isTrue);

      final mocha = await call('GET', '/products', token: token, query: {'q': 'MOCHA'});
      expect((mocha.body!['items'] as List).map((p) => (p as Map)['name']),
          containsAll(['Caffe Mocha', 'Mocha Fusi']));
    });

    test('preços em R\$ do seed (Caffe Mocha M = 14,90) e Iced Latte indisponível', () async {
      final mocha = await call('GET', '/products/p_caffe_mocha', token: token);
      final sizes = (mocha.body!['sizes'] as List).cast<Map>();
      expect(sizes.firstWhere((s) => s['code'] == 'M')['price'], 14.90);
      final iced = await call('GET', '/products/p_iced_latte', token: token);
      expect(iced.body!['isAvailable'], isFalse);
    });

    test('produto inexistente → 404; id fora do formato → 400', () async {
      final missing = await call('GET', '/products/nao_existe', token: token);
      expect((missing.statusCode, code(missing)), (404, 'product_not_found'));
      final bad = await call('GET', '/products/${Uri.encodeComponent('P!')}', token: token);
      expect((bad.statusCode, code(bad)), (400, 'validation_error'));
    });

    test('busca acima de 60 caracteres e categoria fora do formato → 400', () async {
      final longQ = await call('GET', '/products', token: token, query: {'q': 'a' * 61});
      expect((longQ.statusCode, code(longQ)), (400, 'validation_error'));
      final cat = await call('GET', '/products', token: token, query: {'categoryId': 'Latte!'});
      expect((cat.statusCode, code(cat)), (400, 'validation_error'));
    });
  });

  group('valores e pedidos', () {
    late String token;
    setUp(() async => token = await login());

    test('quote com entrega: R\$ 14,90 + taxa 5,00 (cheia 7,00) = 19,90', () async {
      final r = await call('POST', '/orders/quote', token: token, body: {
        'deliveryType': 'deliver',
        'items': [
          {'productId': 'p_caffe_mocha', 'size': 'M', 'quantity': 1},
        ],
      });
      expect(r.statusCode, 200);
      expect(r.body, {
        'subtotal': 14.90,
        'deliveryFeeOriginal': 7.00,
        'deliveryFee': 5.00,
        'discount': 2.00,
        'discountLabel': '1 desconto aplicado',
        'total': 19.90,
      });
    });

    test('quote com retirada: sem taxa e sem desconto', () async {
      final r = await call('POST', '/orders/quote', token: token, body: {
        'deliveryType': 'pick_up',
        'items': [
          {'productId': 'p_americano', 'size': 'L', 'quantity': 2},
        ],
      });
      expect(r.body!['subtotal'], 25.80);
      expect(r.body!['deliveryFee'], 0);
      expect(r.body!['discountLabel'], isNull);
      expect(r.body!['total'], 25.80);
    });

    test('carrinho vazio → 400 empty_cart', () async {
      final r = await call('POST', '/orders/quote', token: token, body: {'deliveryType': 'deliver', 'items': []});
      expect((r.statusCode, code(r)), (400, 'empty_cart'));
    });

    test('produto inexistente → 422 invalid_item; indisponível → 422 product_unavailable', () async {
      final missing = await call('POST', '/orders/quote', token: token, body: {
        'deliveryType': 'deliver',
        'items': [
          {'productId': 'p_nao_existe', 'size': 'M', 'quantity': 1},
        ],
      });
      expect((missing.statusCode, code(missing)), (422, 'invalid_item'));
      final iced = await placeOrder(token, deliverOrder(product: 'p_iced_latte'));
      expect((iced.statusCode, code(iced)), (422, 'product_unavailable'));
    });

    test('tamanho fora de S/M/L e quantidade como texto → 400', () async {
      final size = await call('POST', '/orders/quote', token: token, body: {
        'deliveryType': 'deliver',
        'items': [
          {'productId': 'p_caffe_mocha', 'size': 'XL', 'quantity': 1},
        ],
      });
      expect((size.statusCode, code(size)), (400, 'validation_error'));
      final qty = await call('POST', '/orders/quote', token: token, body: {
        'deliveryType': 'deliver',
        'items': [
          {'productId': 'p_caffe_mocha', 'size': 'M', 'quantity': '2'},
        ],
      });
      expect((qty.statusCode, code(qty)), (400, 'validation_error'));
    });

    test('pedido criado → 201 com Carlos Lima e status placed', () async {
      final r = await placeOrder(token, deliverOrder(quantity: 2));
      expect(r.statusCode, 201);
      expect(r.body!['status'], 'placed');
      expect(r.body!['paymentMethod'], 'pix');
      expect((r.body!['courier'] as Map)['name'], 'Carlos Lima');
      expect((r.body!['summary'] as Map)['total'], 34.80);
    });

    test('forma de pagamento fora de pix/credit/debit → 422 invalid_payment_method', () async {
      final r = await placeOrder(token, deliverOrder(payment: 'cash'));
      expect((r.statusCode, code(r)), (422, 'invalid_payment_method'));
    });

    test('entrega sem endereço → 422 address_required', () async {
      final r = await placeOrder(token, deliverOrder()..remove('address'));
      expect((r.statusCode, code(r)), (422, 'address_required'));
    });

    test('sem Idempotency-Key ou fora do formato → 400', () async {
      final none = await call('POST', '/orders', token: token, body: deliverOrder());
      expect((none.statusCode, code(none)), (400, 'validation_error'));
      final bad = await placeOrder(token, deliverOrder(), 'curta');
      expect((bad.statusCode, code(bad)), (400, 'validation_error'));
    });

    test('mesma chave e mesmo corpo → o mesmo pedido, marcado como repetição', () async {
      final k = key();
      final first = await placeOrder(token, deliverOrder(), k);
      final again = await placeOrder(token, deliverOrder(), k);
      expect(first.statusCode, 201);
      expect(again.statusCode, 201);
      expect(again.body!['id'], first.body!['id']);
      expect(again.headers['idempotent-replayed'], 'true');
      expect(first.headers['idempotent-replayed'], isNull);
      final other = await placeOrder(token, deliverOrder());
      expect(other.body!['id'], isNot(first.body!['id']));
    });

    test('mesma chave com outro corpo → 422 idempotency_key_reused', () async {
      final k = key();
      await placeOrder(token, deliverOrder(), k);
      final r = await placeOrder(token, deliverOrder(quantity: 3), k);
      expect((r.statusCode, code(r)), (422, 'idempotency_key_reused'));
    });

    test('GET /orders/{id} não altera o pedido; só o avanço de demonstração muda', () async {
      final id = (await placeOrder(token, deliverOrder())).body!['id'] as String;
      for (var i = 0; i < 3; i++) {
        final r = await call('GET', '/orders/$id', token: token);
        expect(r.body!['status'], 'placed');
      }
      final advanced = await call('POST', '/demo/orders/$id/advance', token: await admin());
      expect(advanced.body!['status'], 'preparing');
    });

    test('avanço na entrega e na retirada, idempotente no fim (1.4.0, 016 regras 1 e 2)', () async {
      final deliver = (await placeOrder(token, deliverOrder())).body!['id'] as String;
      final seen = <String>[];
      for (var i = 0; i < 5; i++) {
        final r = await call('POST', '/demo/orders/$deliver/advance', token: await admin());
        seen.add(r.body!['status'] as String);
      }
      expect(seen, ['preparing', 'awaiting_courier', 'on_the_way', 'at_door', 'at_door']);

      final pick = (await placeOrder(token, {
        'deliveryType': 'pick_up',
        'paymentMethod': 'debit',
        'items': [
          {'productId': 'p_flat_white', 'size': 'S', 'quantity': 1},
        ],
      }))
          .body!['id'] as String;
      final picked = <String>[];
      for (var i = 0; i < 4; i++) {
        final r = await call('POST', '/demo/orders/$pick/advance', token: await admin());
        picked.add(r.body!['status'] as String);
      }
      expect(picked, ['preparing', 'ready_for_pickup', 'picked_up', 'picked_up']);
    });

    test('pedido inexistente → 404; id fora do formato → 400', () async {
      final missing = await call('GET', '/orders/ord_999999', token: token);
      expect((missing.statusCode, code(missing)), (404, 'order_not_found'));
      final bad = await call('GET', '/orders/${Uri.encodeComponent('1;drop')}', token: token);
      expect((bad.statusCode, code(bad)), (400, 'validation_error'));
    });
  });

  group('textos maliciosos (portão 1.5.0)', () {
    late String token;
    setUp(() async => token = await login());

    for (final (i, text) in maliciousTexts.indexed) {
      final label = 'texto ${i + 1} (${text.length} caracteres)';

      test('$label no e-mail → 400', () async {
        final r = await call('POST', '/auth/login', body: {'email': text, 'password': '123456'});
        expect((r.statusCode, code(r)), (400, 'validation_error'));
      });

      test('$label na senha → 400 ou 401, nunca 500', () async {
        final r = await call('POST', '/auth/login', body: {'email': unknownEmail(), 'password': text});
        expect(r.statusCode, anyOf(400, 401));
      });

      test('$label na busca → lista vazia ou 400', () async {
        final r = await call('GET', '/products', token: token, query: {'q': text});
        if (r.statusCode == 200) {
          expect(r.body!['items'], isEmpty);
        } else {
          expect((r.statusCode, code(r)), (400, 'validation_error'));
        }
      });

      test('$label na categoria e no id → 400 (ou vazio/404 se o texto já é um id válido)', () async {
        final validId = RegExp(r'^[a-z0-9_]{1,40}$').hasMatch(text);
        final cat = await call('GET', '/products', token: token, query: {'categoryId': text});
        final id = await call('GET', '/products/${Uri.encodeComponent(text)}', token: token);
        if (validId) {
          expect(cat.body!['items'], isEmpty);
          expect((id.statusCode, code(id)), (404, 'product_not_found'));
        } else {
          expect((cat.statusCode, code(cat)), (400, 'validation_error'));
          expect((id.statusCode, code(id)), (400, 'validation_error'));
        }
      });

      test('$label no tipo de entrega e na forma de pagamento → 400 ou 422', () async {
        final type = await placeOrder(token, deliverOrder()..['deliveryType'] = text);
        expect((type.statusCode, code(type)), (400, 'validation_error'));
        final pay = await placeOrder(token, deliverOrder(payment: text));
        expect(pay.statusCode, anyOf(400, 422));
      });

      test('$label no endereço → 400 ou guardado como texto, sem efeito', () async {
        final body = deliverOrder()..['address'] = {'title': text, 'line': text};
        final r = await placeOrder(token, body);
        if (r.statusCode == 201) {
          expect((r.body!['address'] as Map)['title'], text);
        } else {
          expect((r.statusCode, code(r)), (400, 'validation_error'));
        }
      });
    }
  });

  // ================================================================ onda 2 (contrato 1.1.0)

  const terms = {'termsVersion': '1.0', 'privacyVersion': '3.0'};
  var seq = 0;
  Map<String, dynamic> newAccount({String? password}) {
    final n = '${random.nextInt(1 << 20)}${seq++}';
    return {
      'name': 'Joana Prado',
      'username': 'joana$n',
      'email': 'joana$n@coffee.dev',
      'password': password ?? 'cafe1234',
      'acceptedTerms': terms,
    };
  }

  group('contas (005)', () {
    test('login por usuário (identifier) e pelo apelido email → AuthResult', () async {
      final byUser = await call('POST', '/auth/login',
          body: {'identifier': demoUsername.toUpperCase(), 'password': demoPassword, 'remember': 'body'});
      expect(byUser.statusCode, 200);
      expect(byUser.body!['rememberToken'], isA<String>());
      final user = byUser.body!['user'] as Map;
      expect(user['provider'], 'password');
      expect(user['termsAccepted'], isTrue);
      expect(user['hasAddress'], isTrue);
    });

    test('mensagem única "Usuário ou senha incorretos."', () async {
      final wrong = await call('POST', '/auth/login', body: {'identifier': demoUsername, 'password': 'errada1'});
      final ghost = await call('POST', '/auth/login', body: {'identifier': 'fantasma', 'password': 'errada1'});
      expect((wrong.statusCode, code(wrong)), (401, 'invalid_credentials'));
      expect((wrong.body!['error'] as Map)['message'], 'Usuário ou senha incorretos.');
      expect((ghost.body!['error'] as Map)['message'], (wrong.body!['error'] as Map)['message']);
    });

    test('cadastro → 201 com sessão; repetidos → 409; senha fraca lista as regras', () async {
      final body = newAccount();
      final r = await call('POST', '/auth/register', body: body);
      expect(r.statusCode, 201);
      expect(r.body!['emailConfirmation'], 'auto_approved');
      expect((r.body!['user'] as Map)['hasAddress'], isFalse);
      final again = await call('POST', '/auth/register', body: {...newAccount(), 'email': body['email']});
      expect((again.statusCode, code(again)), (409, 'email_taken'));
      final sameUser = await call('POST', '/auth/register', body: {...newAccount(), 'username': body['username']});
      expect((sameUser.statusCode, code(sameUser)), (409, 'username_taken'));
      final weak = await call('POST', '/auth/register', body: newAccount(password: 'abcdefgh'));
      expect((weak.statusCode, code(weak)), (400, 'validation_error'));
      final rules = [for (final f in ((weak.body!['error'] as Map)['details'] as Map)['fields'] as List) (f as Map)['rule']];
      expect(rules, contains('digit'));
      final old = await call('POST', '/auth/register',
          body: {...newAccount(), 'acceptedTerms': {'termsVersion': '0.1', 'privacyVersion': '3.0'}});
      expect((old.statusCode, code(old)), (409, 'terms_outdated'));
    });

    test('Google e Apple simulados; comprovante falso → 401 invalid_grant', () async {
      final g = await call('POST', '/auth/external', body: {'provider': 'google', 'grant': 'demo-google'});
      expect(g.statusCode, 200);
      expect((g.body!['user'] as Map)['provider'], 'google');
      final a = await call('POST', '/auth/external', body: {'provider': 'apple', 'grant': 'demo-apple'});
      expect((a.body!['user'] as Map)['provider'], 'apple');
      final bad = await call('POST', '/auth/external', body: {'provider': 'google', 'grant': 'falso'});
      expect((bad.statusCode, code(bad)), (401, 'invalid_grant'));
      final enumErr = await call('POST', '/auth/external', body: {'provider': 'facebook', 'grant': 'x'});
      expect((enumErr.statusCode, code(enumErr)), (400, 'validation_error'));
    });

    test('conta lembrada: remembered, resume gira, reuso esquece; logout esquece', () async {
      final login = await call('POST', '/auth/login',
          body: {'identifier': demoEmail, 'password': demoPassword, 'remember': 'body'});
      final first = login.body!['rememberToken'] as String;
      final card = await call('POST', '/auth/remembered', body: {'rememberToken': first});
      expect(card.statusCode, 200);
      expect(card.body!['initials'], 'AS');
      expect(card.body!['sessionActive'], isTrue);
      final resumed = await call('POST', '/auth/resume', body: {'rememberToken': first});
      expect(resumed.statusCode, 200);
      final second = resumed.body!['rememberToken'] as String;
      final reuse = await call('POST', '/auth/resume', body: {'rememberToken': first});
      expect((reuse.statusCode, code(reuse)), (404, 'remembered_not_found'));
      final gone = await call('POST', '/auth/remembered', body: {'rememberToken': second});
      expect((gone.statusCode, code(gone)), (404, 'remembered_not_found'));

      final again = await call('POST', '/auth/login',
          body: {'identifier': demoEmail, 'password': demoPassword, 'remember': 'body'});
      await call('POST', '/auth/logout', token: again.body!['token'] as String);
      final forgotten = await call('POST', '/auth/remembered', body: {'rememberToken': again.body!['rememberToken']});
      expect(code(forgotten), 'remembered_not_found');
    });

    test('sem lembrete → 404 remembered_not_found', () async {
      final r = await call('POST', '/auth/remembered', body: const {});
      expect((r.statusCode, code(r)), (404, 'remembered_not_found'));
    });

    test('recuperação: mesma resposta sempre; código errado → 400 invalid_code', () async {
      final known = await call('POST', '/auth/password/forgot', body: {'identifier': demoUsername});
      final ghost = await call('POST', '/auth/password/forgot', body: {'identifier': unknownEmail()});
      expect(known.statusCode, 202);
      expect(ghost.body, known.body);
      final bad = await call('POST', '/auth/password/reset',
          body: {'identifier': demoUsername, 'code': '000000', 'newPassword': 'novaSenha9'});
      expect((bad.statusCode, code(bad)), (400, 'invalid_code'));
      final format = await call('POST', '/auth/password/reset',
          body: {'identifier': demoUsername, 'code': '12ab', 'newPassword': 'novaSenha9'});
      expect((format.statusCode, code(format)), (400, 'validation_error'));
    });

    test('recuperação completa pela caixa de demonstração', () async {
      if (target.demoKey == null) return;
      await call('POST', '/auth/password/forgot', body: {'identifier': demoUsername});
      final inbox = await call('GET', '/demo/inbox', query: {'to': demoUsername});
      expect(inbox.statusCode, 200);
      final text = ((inbox.body!['messages'] as List).first as Map)['body'] as String;
      final sixDigits = RegExp(r'\d{6}').firstMatch(text)!.group(0)!;
      final ok = await call('POST', '/auth/password/reset',
          body: {'identifier': demoUsername, 'code': sixDigits, 'newPassword': 'novaSenha9'});
      expect(ok.statusCode, 204);
      final login = await call('POST', '/auth/login', body: {'identifier': demoUsername, 'password': 'novaSenha9'});
      expect(login.statusCode, 200);
    });

    test('caixa de demonstração desligada → 403 demo_disabled', () async {
      final off = target.makeDemoOffClient;
      if (off == null) return;
      final r = await call('GET', '/demo/inbox', query: {'to': demoUsername}, client: off());
      expect((r.statusCode, code(r)), (403, 'demo_disabled'));
    });

    test('foto: texto disfarçado → 415; sem sessão → 401; DELETE → iniciais', () async {
      final token = await login();
      final fake = await api(ContractRequest(
          method: 'PUT',
          path: '/me/avatar',
          rawBody: '<script>'.codeUnits,
          headers: {'Authorization': 'Bearer $token', 'content-type': 'image/png'}));
      expect(fake.statusCode, 415);
      final png = await api(ContractRequest(
          method: 'PUT',
          path: '/me/avatar',
          rawBody: const [0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A, 0, 0],
          headers: {'Authorization': 'Bearer $token', 'content-type': 'image/png'}));
      expect(png.statusCode, 200);
      expect(png.body!['avatarUrl'], startsWith('/v1/avatars/'));
      final removed = await call('DELETE', '/me/avatar', token: token);
      expect(removed.body!['avatarUrl'], isNull);
      final anon = await call('DELETE', '/me/avatar');
      expect((anon.statusCode, code(anon)), (401, 'unauthorized'));
    });
  });

  group('termos (021-A)', () {
    test('GET /legal e documentos públicos; tipo desconhecido → 404', () async {
      final v = await call('GET', '/legal');
      expect((v.body!['terms'] as Map)['version'], '1.0');
      final credits = await call('GET', '/legal/credits');
      expect(credits.body!['body'], contains('Malfate'));
      final none = await call('GET', '/legal/cookies');
      expect((none.statusCode, code(none)), (404, 'not_found'));
    });

    test('versão nova: rotas bloqueadas até aceitar; aceite velho → 409', () async {
      final key = target.demoKey;
      if (key == null) return;
      final token = await login();
      final pub = await call('POST', '/demo/legal/terms/publish',
          body: {'changesSummary': 'Novo prazo de cancelamento.'}, headers: {'X-Demo-Key': key});
      expect(pub.body!['version'], '1.1');
      final blocked = await call('GET', '/products', token: token);
      expect((blocked.statusCode, code(blocked)), (403, 'terms_acceptance_required'));
      expect((await call('GET', '/me', token: token)).body!['termsAccepted'], isFalse);
      final old = await call('POST', '/me/legal-acceptance', token: token, body: terms);
      expect((old.statusCode, code(old)), (409, 'terms_outdated'));
      final ok = await call('POST', '/me/legal-acceptance',
          token: token, body: {'termsVersion': '1.1', 'privacyVersion': '3.0'});
      expect(ok.body!['termsAccepted'], isTrue);
      expect((await call('GET', '/products', token: token)).statusCode, 200);
    });

    test('publicar sem chave → 403 demo_disabled', () async {
      final r = await call('POST', '/demo/legal/terms/publish', body: {'changesSummary': 'x'});
      expect((r.statusCode, code(r)), (403, 'demo_disabled'));
    });
  });

  group('endereço (014-A)', () {
    Map<String, dynamic> address([String cep = '77001-002']) =>
        {'cep': cep, 'street': 'Praça Girassóis', 'district': 'Plano Diretor Norte', 'block': 'Quadra 104 Norte', 'lot': '10'};

    test('CEP: Palmas → 200; fora → 422; inexistente → 404; inválido → 422', () async {
      final token = await login();
      final ok = await call('GET', '/cep/77001-002', token: token);
      expect(ok.statusCode, 200);
      expect(ok.body!['city'], 'Palmas');
      final out = await call('GET', '/cep/01001000', token: token);
      expect((out.statusCode, code(out)), (422, 'outside_service_area'));
      final none = await call('GET', '/cep/77060000', token: token);
      expect((none.statusCode, code(none)), (404, 'cep_not_found'));
      final bad = await call('GET', '/cep/123', token: token);
      expect((bad.statusCode, code(bad)), (422, 'invalid_cep'));
    });

    test('PUT /me/address salva e o /me passa a ter endereço', () async {
      final reg = await call('POST', '/auth/register', body: newAccount());
      final token = reg.body!['token'] as String;
      final saved = await call('PUT', '/me/address', token: token, body: address());
      expect(saved.statusCode, 200);
      expect(saved.body!['formatted'], 'Quadra 104 Norte, Praça Girassóis, Lote 10, Plano Diretor Norte, Palmas-TO');
      expect(saved.body!['pointStatus'], 'pending');
      final me = await call('GET', '/me', token: token);
      expect(me.body!['hasAddress'], isTrue);
      final outside = await call('PUT', '/me/address', token: token, body: address('01001000'));
      expect((outside.statusCode, code(outside)), (422, 'outside_service_area'));
    });

    // `%`, `_` e `../../etc/passwd` só têm caracteres aceitos num endereço: viram texto, nunca caminho (009 T008).
    for (final text in maliciousTexts.where((t) => t != '%' && t != '_' && t != '../../etc/passwd')) {
      final label = text.length > 20 ? '${text.substring(0, 20)}…' : text;
      test('texto malicioso no endereço ($label) → 400', () async {
        final token = await login();
        final r = await call('PUT', '/me/address', token: token, body: address()..['street'] = text);
        expect((r.statusCode, code(r)), (400, 'validation_error'));
      });
    }
  });

  // ================================================================ onda 3 (contrato 1.2.0)

  const daviEmail = 'davi@coffee.dev';
  List<String> ids(ContractResponse r) => [for (final p in r.body!['items'] as List) (p as Map)['id'] as String];

  group('catálogo 1.2.0 (006)', () {
    late String token;
    setUp(() async => token = await login());

    test('regra 1: grão, perfil e ml em todo produto; índice ausente vem null', () async {
      final all = await call('GET', '/products', token: token);
      for (final p in (all.body!['items'] as List).cast<Map>()) {
        expect(p.containsKey('bean'), isTrue, reason: '${p['id']}');
        expect(p.containsKey('profile'), isTrue, reason: '${p['id']}');
        for (final s in (p['sizes'] as List).cast<Map>()) {
          expect(s['ml'], isA<int>());
        }
      }
      final mocha = await call('GET', '/products/p_caffe_mocha', token: token);
      expect((mocha.body!['bean'] as Map)['name'], 'Arábica Cerrado Mineiro');
      expect(mocha.body!['profile'], {'bitterness': 3.5, 'sweetness': 3.0, 'acidity': 1.0, 'body': 4.5});
      expect([for (final s in mocha.body!['sizes'] as List) (s as Map)['ml']], [150, 250, 350]);
      final americano = await call('GET', '/products/p_americano', token: token);
      expect((americano.body!['profile'] as Map)['sweetness'], 0);
      final iced = await call('GET', '/products/p_iced_latte', token: token);
      expect((iced.body!['profile'] as Map)['acidity'], isNull);
    });

    test('regra 2: rating e reviewCount batem com /reviews', () async {
      final all = await call('GET', '/products', token: token);
      for (final p in (all.body!['items'] as List).cast<Map>()) {
        final r = await call('GET', '/products/${p['id']}/reviews', token: token, query: {'limit': '20'});
        expect(r.body!['average'], p['rating'], reason: '${p['id']}');
        expect(r.body!['total'], p['reviewCount'], reason: '${p['id']}');
      }
      final mocha = await call('GET', '/products/p_caffe_mocha', token: token);
      expect((mocha.body!['rating'], mocha.body!['reviewCount']), (4.8, 4));
      final iced = await call('GET', '/products/p_iced_latte/reviews', token: token);
      expect(iced.body, {'average': 0, 'total': 0, 'items': [], 'nextOffset': null});
    });

    test('regra 3: avaliações paginadas, da mais recente, sem repetir; erros 400 e 404', () async {
      final first = await call('GET', '/products/p_caffe_mocha/reviews', token: token, query: {'limit': '2'});
      expect((first.body!['items'] as List).length, 2);
      expect(first.body!['nextOffset'], 2);
      final second = await call('GET', '/products/p_caffe_mocha/reviews',
          token: token, query: {'limit': '2', 'offset': '2'});
      expect(second.body!['nextOffset'], isNull);
      final all = [...ids(first), ...ids(second)];
      expect(all.toSet().length, 4);
      final dates = [
        for (final r in [...first.body!['items'] as List, ...second.body!['items'] as List])
          DateTime.parse((r as Map)['createdAt'] as String),
      ];
      for (var i = 1; i < dates.length; i++) {
        expect(dates[i].isAfter(dates[i - 1]), isFalse);
      }
      for (final r in (first.body!['items'] as List).cast<Map>()) {
        expect(r['authorName'], matches(RegExp(r'^\S+ [A-ZÀ-Ú]\.$')));
        expect(r.containsKey('userId'), isFalse);
      }
      for (final q in [{'limit': '0'}, {'limit': '21'}, {'limit': 'abc'}, {'offset': '-1'}, {'offset': '10001'}]) {
        final bad = await call('GET', '/products/p_caffe_mocha/reviews', token: token, query: q);
        expect((bad.statusCode, code(bad)), (400, 'validation_error'), reason: '$q');
      }
      final missing = await call('GET', '/products/nao_existe/reviews', token: token);
      expect((missing.statusCode, code(missing)), (404, 'product_not_found'));
    });

    test('regra 4: favoritos idempotentes, por conta, entre sessões', () async {
      expect(ids(await call('GET', '/me/favorites', token: token)), isEmpty);
      expect((await call('PUT', '/me/favorites/p_flat_white', token: token)).statusCode, 204);
      expect((await call('PUT', '/me/favorites/p_flat_white', token: token)).statusCode, 204);
      expect((await call('PUT', '/me/favorites/p_iced_latte', token: token)).statusCode, 204);
      expect(ids(await call('GET', '/me/favorites', token: token)), ['p_iced_latte', 'p_flat_white']);

      final again = await login();
      expect(ids(await call('GET', '/me/favorites', token: again)), ['p_iced_latte', 'p_flat_white']);
      final davi = await login(daviEmail);
      expect(ids(await call('GET', '/me/favorites', token: davi)), isEmpty);
      expect((await call('DELETE', '/me/favorites/p_flat_white', token: davi)).statusCode, 204);
      expect(ids(await call('GET', '/me/favorites', token: token)), contains('p_flat_white'));

      expect((await call('DELETE', '/me/favorites/p_flat_white', token: token)).statusCode, 204);
      expect((await call('DELETE', '/me/favorites/p_flat_white', token: token)).statusCode, 204);
      expect(ids(await call('GET', '/me/favorites', token: token)), ['p_iced_latte']);
      final missing = await call('PUT', '/me/favorites/nao_existe', token: token);
      expect((missing.statusCode, code(missing)), (404, 'product_not_found'));
      expect((await call('DELETE', '/me/favorites/nao_existe', token: token)).statusCode, 204);
    });

    test('regra 5: indicação do dia pelos pedidos (Ana) e mais pedido (Davi)', () async {
      final ana = await call('GET', '/me/recommendation', token: token);
      expect(ana.statusCode, 200);
      expect((ana.body!['product'] as Map)['id'], 'p_caffe_panna');
      expect(ana.body!['reason'], 'your_orders');
      expect(ana.body!['relation'], 'category');
      expect((ana.body!['basedOn'] as Map)['productId'], 'p_americano');
      expect(ana.body!['chance'], inInclusiveRange(0, 1));
      final same = await call('GET', '/me/recommendation', token: token);
      expect(same.body, ana.body);

      final davi = await call('GET', '/me/recommendation', token: await login(daviEmail));
      expect((davi.body!['product'] as Map)['id'], 'p_caffe_mocha');
      expect((davi.body!['product'] as Map)['isAvailable'], isTrue);
      expect(davi.body!['reason'], 'most_ordered');
      expect(davi.body!['basedOn'], isNull);
      expect(davi.body!['relation'], isNull);
    });

    test('regra 6: sem token → 401 em todas as rotas novas', () async {
      for (final (method, path) in const [
        ('GET', '/products/p_caffe_mocha/reviews'),
        ('GET', '/me/favorites'),
        ('PUT', '/me/favorites/p_caffe_mocha'),
        ('DELETE', '/me/favorites/p_caffe_mocha'),
        ('GET', '/me/recommendation'),
        ('GET', '/catalog/products'),
        ('GET', '/catalog/popular'),
      ]) {
        final r = await call(method, path);
        expect((r.statusCode, code(r)), (401, 'unauthorized'), reason: '$method $path');
      }
    });

    for (final text in maliciousTexts) {
      final label = text.length > 20 ? '${text.substring(0, 20)}…' : text;
      test('regra 6: texto malicioso no productId ($label) → 400 ou 404', () async {
        final path = Uri.encodeComponent(text);
        final validId = RegExp(r'^[a-z0-9_]{1,40}$').hasMatch(text);
        final reviews = await call('GET', '/products/$path/reviews', token: token);
        final put = await call('PUT', '/me/favorites/$path', token: token);
        final del = await call('DELETE', '/me/favorites/$path', token: token);
        if (validId) {
          expect(reviews.statusCode, 404);
          expect(put.statusCode, 404);
          expect(del.statusCode, 204);
        } else {
          for (final r in [reviews, put, del]) {
            expect((r.statusCode, code(r)), (400, 'validation_error'));
          }
        }
      });
    }

    test('termos pendentes → 403 nas rotas novas', () async {
      final key = target.demoKey;
      if (key == null) return;
      await call('POST', '/demo/legal/terms/publish', body: {'changesSummary': 'Teste.'}, headers: {'X-Demo-Key': key});
      for (final path in const ['/me/favorites', '/me/recommendation', '/catalog/products', '/catalog/popular']) {
        final r = await call('GET', path, token: token);
        expect((r.statusCode, code(r)), (403, 'terms_acceptance_required'), reason: path);
      }
    });
  });

  group('busca 1.2.0 (031)', () {
    late String token;
    setUp(() async => token = await login());

    Future<ContractResponse> search(Map<String, String> query) =>
        call('GET', '/catalog/products', token: token, query: query);

    test('regra 2: validação de q, limit, offset e categoryId → 400', () async {
      for (final q in [
        {'q': 'a'},
        {'q': 'a' * 51},
        {'q': 'a' * 10000},
        {'limit': '0'},
        {'limit': '21'},
        {'limit': '-1'},
        {'limit': 'abc'},
        {'offset': '-1'},
        {'offset': '10001'},
        {'categoryId': "la'tte"},
        {'categoryId': '<b>'},
        {'categoryId': 'la tte'},
      ]) {
        final r = await search(q);
        expect((r.statusCode, code(r)), (400, 'validation_error'), reason: '$q');
      }
    });

    test('regra 3: resultados com o seed, na ordem', () async {
      const expected = {
        'mocha': ['p_mocha_fusi', 'p_caffe_mocha'],
        'latte': ['p_iced_latte', 'p_caffe_mocha'],
        'cafe': ['p_americano'],
        'Café': ['p_americano'],
        'cerrado': ['p_caffe_mocha'],
        'minas': ['p_flat_white', 'p_iced_latte'],
        'leite': ['p_caffe_mocha', 'p_caramel_machiato', 'p_flat_white', 'p_mocha_fusi', 'p_americano', 'p_iced_latte'],
        'zzz': <String>[],
        '%%': <String>[],
        '  MOCHA  ': ['p_mocha_fusi', 'p_caffe_mocha'],
      };
      for (final e in expected.entries) {
        final r = await search({'q': e.key});
        expect(ids(r), e.value, reason: e.key);
        expect(r.body!['total'], e.value.length, reason: e.key);
      }
    });

    test('regra 4: paginação sem repetir nem pular', () async {
      final first = await search({'q': 'leite', 'limit': '4'});
      expect((ids(first).length, first.body!['total'], first.body!['nextOffset']), (4, 6, 4));
      final second = await search({'q': 'leite', 'limit': '4', 'offset': '4'});
      expect((ids(second).length, second.body!['nextOffset']), (2, null));
      final all = await search({'q': 'leite'});
      expect([...ids(first), ...ids(second)], ids(all));
    });

    test('regra 5: catálogo sem termo, por categoria e categoria inexistente', () async {
      final all = await search({});
      expect(all.body!['total'], 7);
      expect(ids(all), [
        'p_caffe_mocha', 'p_flat_white', 'p_mocha_fusi', 'p_caffe_panna',
        'p_caramel_machiato', 'p_americano', 'p_iced_latte',
      ]);
      expect(all.body!['nextOffset'], isNull);
      final latte = await search({'categoryId': 'latte'});
      expect(ids(latte), ['p_caffe_mocha', 'p_flat_white', 'p_iced_latte']);
      expect(latte.body!['total'], 3);
      final none = await search({'categoryId': 'nao_existe'});
      expect(ids(none), isEmpty);
      expect((none.body!['total'], none.body!['nextOffset']), (0, null));
      final both = await search({'categoryId': 'machiato', 'q': 'mocha'});
      expect(ids(both), ['p_mocha_fusi']);
    });

    test('regra 6: mais pedidos, até 5, só disponíveis', () async {
      final r = await call('GET', '/catalog/popular', token: token);
      final list = ids(r);
      expect(list.first, 'p_caffe_mocha');
      expect(list.length, lessThanOrEqualTo(5));
      expect(list, isNot(contains('p_iced_latte')));
      expect(list, ['p_caffe_mocha', 'p_americano', 'p_flat_white', 'p_mocha_fusi', 'p_caffe_panna']);
    });

    for (final text in maliciousTexts) {
      final label = text.length > 20 ? '${text.substring(0, 20)}…' : text;
      test('regra 7: texto malicioso na busca ($label) → 400 ou lista vazia', () async {
        final r = await search({'q': text});
        if (r.statusCode == 200) {
          expect(r.body!['items'], isEmpty);
          expect(r.body!['total'], 0);
        } else {
          expect((r.statusCode, code(r)), (400, 'validation_error'));
        }
      });
    }

    test('regra 8: buscar não muda produtos nem notas', () async {
      final before = await call('GET', '/products', token: token);
      await search({'q': 'mocha'});
      await call('GET', '/catalog/popular', token: token);
      final after = await call('GET', '/products', token: token);
      expect(after.body, before.body);
    });
  });

  // ================================================================ onda 4 (contrato 1.3.0)

  /// Esvazia o carrinho da conta (a bateria por HTTP roda num servidor sem reset entre testes) e
  /// desiste de um Pix que tenha ficado aguardando (015), para não travar o próximo pedido.
  Future<void> clearCart(String token) async {
    final r = await call('GET', '/me/cart', token: token);
    final pending = r.body!['pendingPayment'] as Map?;
    if (pending != null) await call('POST', '/orders/${pending['orderId']}/pix/cancel', token: token);
    for (final line in (r.body!['lines'] as List).cast<Map>()) {
      await call('DELETE', '/me/cart/items/${line['lineId']}', token: token);
    }
  }

  Future<ContractResponse> addToCart(String token, String product, {String size = 'M', int quantity = 1}) =>
      call('POST', '/me/cart/items', token: token, body: {'productId': product, 'size': size, 'quantity': quantity});

  Future<Map<String, dynamic>> cartOf(String token) async =>
      (await call('GET', '/me/cart', token: token)).body!;

  Future<String> firstCardId(String token) async =>
      (((await call('GET', '/me/cards', token: token)).body!['items'] as List).first as Map)['id'] as String;

  /// Pedido do carrinho (1.3.0, sem `items`): retirada, para não depender do endereço.
  Map<String, dynamic> cartOrder({String payment = 'credit', String? cardId, String cvv = '123', num? expectedTotal}) => {
        'deliveryType': 'pick_up',
        'paymentMethod': payment,
        if (cardId != null) 'card': {'savedCardId': cardId, 'cvv': cvv},
        if (expectedTotal != null) 'expectedTotal': expectedTotal,
      };

  group('carrinho 1.3.0 (007)', () {
    late String token;
    setUp(() async {
      token = await login();
      await clearCart(token);
    });

    test('regra 1: carrinho vazio → sem linhas, count 0 e total = taxa de entrega', () async {
      final cart = await cartOf(token);
      expect(cart['lines'], isEmpty);
      expect(cart['count'], 0);
      expect(cart['deliveryType'], 'deliver');
      expect((cart['summary'] as Map)['total'], 5.00);
      final pick = await call('GET', '/me/cart', token: token, query: {'deliveryType': 'pick_up'});
      expect((pick.body!['summary'] as Map)['total'], 0);
      final bad = await call('GET', '/me/cart', token: token, query: {'deliveryType': 'drone'});
      expect((bad.statusCode, code(bad)), (400, 'validation_error'));
    });

    test('regra 2: mesmo café e tamanho soma; outro tamanho é outra linha', () async {
      await addToCart(token, 'p_caffe_mocha');
      final twice = await addToCart(token, 'p_caffe_mocha');
      expect(twice.statusCode, 200);
      expect(twice.body!['lines'], hasLength(1));
      expect(((twice.body!['lines'] as List).first as Map)['quantity'], 2);
      expect(((twice.body!['lines'] as List).first as Map)['lineTotal'], 29.80);
      final large = await addToCart(token, 'p_caffe_mocha', size: 'L');
      expect(large.body!['lines'], hasLength(2));
      expect(large.body!['count'], 3);
    });

    test('regra 3: PATCH muda a quantidade e o resumo; DELETE duas vezes → 200 nas duas', () async {
      final added = await addToCart(token, 'p_americano');
      final lineId = ((added.body!['lines'] as List).first as Map)['lineId'] as String;
      final patched = await call('PATCH', '/me/cart/items/$lineId', token: token, body: {'quantity': 3});
      expect(patched.statusCode, 200);
      expect((patched.body!['summary'] as Map)['subtotal'], 29.70);
      final zero = await call('PATCH', '/me/cart/items/$lineId', token: token, body: {'quantity': 0});
      expect((zero.statusCode, code(zero)), (400, 'validation_error'));
      final first = await call('DELETE', '/me/cart/items/$lineId', token: token);
      final second = await call('DELETE', '/me/cart/items/$lineId', token: token);
      expect((first.statusCode, second.statusCode), (200, 200));
      expect(second.body!['lines'], isEmpty);
      final missing = await call('PATCH', '/me/cart/items/$lineId', token: token, body: {'quantity': 2});
      expect((missing.statusCode, code(missing)), (404, 'cart_line_not_found'));
    });

    test('incluir: limite de 20 unidades, indisponível, inexistente e tamanho inválido', () async {
      await addToCart(token, 'p_flat_white', quantity: 20);
      final over = await addToCart(token, 'p_flat_white');
      expect((over.statusCode, code(over)), (422, 'quantity_limit'));
      final iced = await addToCart(token, 'p_iced_latte');
      expect((iced.statusCode, code(iced)), (422, 'product_unavailable'));
      final ghost = await addToCart(token, 'p_nao_existe');
      expect((ghost.statusCode, code(ghost)), (404, 'product_not_found'));
      final size = await addToCart(token, 'p_caffe_mocha', size: 'XL');
      expect((size.statusCode, code(size)), (400, 'validation_error'));
    });

    test('regra 4: linha de outra conta → 404 cart_line_not_found', () async {
      final added = await addToCart(token, 'p_caffe_mocha');
      final lineId = ((added.body!['lines'] as List).first as Map)['lineId'] as String;
      final other = await target.otherUserToken!();
      final r = await call('PATCH', '/me/cart/items/$lineId', token: other, body: {'quantity': 2});
      expect((r.statusCode, code(r)), (404, 'cart_line_not_found'));
      expect(((await cartOf(token))['lines'] as List).first['quantity'], 1);
    }, skip: target.otherUserToken == null ? 'sem segundo cliente' : false);

    test('regra 5: "sempre aprova" + cartão salvo → approved, placed e carrinho vazio', () async {
      await addToCart(token, 'p_caffe_mocha');
      final r = await placeOrder(token, cartOrder(cardId: await firstCardId(token)));
      expect(r.statusCode, 201);
      expect(r.body!['status'], 'placed');
      final payment = r.body!['payment'] as Map;
      expect(payment['status'], 'approved');
      expect((payment['cardBrand'], payment['cardLast4']), ('visa', '4242'));
      expect((r.body!['items'] as List), hasLength(1));
      expect((await cartOf(token))['lines'], isEmpty);
      final read = await call('GET', '/orders/${r.body!['id']}', token: token);
      expect((read.body!['payment'] as Map)['status'], 'approved');
    });

    test('regra 6: "sempre recusa" → declined, not_paid e carrinho intacto', () async {
      await addToCart(token, 'p_mocha_fusi');
      final r = await placeOrder(token, cartOrder(payment: 'debit', cardId: await firstCardId(token)));
      expect(r.statusCode, 201);
      expect(r.body!['status'], 'not_paid');
      expect((r.body!['payment'] as Map)['status'], 'declined');
      expect((r.body!['payment'] as Map)['reason'], isA<String>());
      expect((await cartOf(token))['count'], 1);
    });

    test('regra 7: "sempre estorna" → refunded com o motivo e carrinho intacto', () async {
      await addToCart(token, 'p_caffe_panna');
      final r = await placeOrder(token, cartOrder(cardId: await firstCardId(token)));
      expect(r.body!['status'], 'not_paid');
      expect((r.body!['payment'] as Map)['status'], 'refunded');
      expect((r.body!['payment'] as Map)['reason'], 'Não foi possível concluir o pedido. O valor foi estornado.');
      expect((await cartOf(token))['count'], 1);
    });

    test('regra 8: a mesma chave 3 vezes → um pedido só', () async {
      await addToCart(token, 'p_americano');
      final body = cartOrder(cardId: await firstCardId(token));
      final k = key();
      final ids = <Object?>{};
      for (var i = 0; i < 3; i++) {
        final r = await placeOrder(token, body, k);
        expect(r.statusCode, 201);
        ids.add(r.body!['id']);
      }
      expect(ids, hasLength(1));
    });

    test('regra 9: cartão obrigatório, cvv só com dígitos, cartão alheio, carrinho vazio', () async {
      final empty = await placeOrder(token, cartOrder(cardId: await firstCardId(token)));
      expect((empty.statusCode, code(empty)), (400, 'empty_cart'));
      await addToCart(token, 'p_caffe_mocha');
      final none = await placeOrder(token, cartOrder());
      expect((none.statusCode, code(none)), (422, 'card_required'));
      final cvv = await placeOrder(token, cartOrder(cardId: await firstCardId(token), cvv: '12a'));
      expect((cvv.statusCode, code(cvv)), (400, 'validation_error'));
      final ghost = await placeOrder(token, cartOrder(cardId: 'card_nao_existe'));
      expect((ghost.statusCode, code(ghost)), (404, 'card_not_found'));
      expect((await cartOf(token))['count'], 1);
    });

    test('regra 10: corpo antigo com items continua aceito e sai pago', () async {
      final r = await placeOrder(token, deliverOrder());
      expect(r.statusCode, 201);
      expect(r.body!['status'], 'placed');
      expect((r.body!['payment'] as Map)['status'], 'approved');
    });

    test('regra 11: cartão do seed mascarado, sem número completo nem código de segurança', () async {
      final r = await call('GET', '/me/cards', token: token);
      expect(r.body!['limit'], 5);
      final card = (r.body!['items'] as List).single as Map;
      expect((card['brand'], card['last4']), ('visa', '4242'));
      final text = jsonEncode(r.body);
      expect(text, isNot(contains('4242424242424242')));
      expect(text.toLowerCase(), isNot(contains('cvv')));
    });

    test('regra 12: expectedTotal diferente → 409 total_changed com o carrinho, sem pedido', () async {
      await addToCart(token, 'p_caffe_mocha');
      final card = await firstCardId(token);
      final r = await placeOrder(token, cartOrder(cardId: card, expectedTotal: 1.00));
      expect((r.statusCode, code(r)), (409, 'total_changed'));
      final cart = ((r.body!['error'] as Map)['details'] as Map)['cart'] as Map;
      expect((cart['summary'] as Map)['total'], 14.90);
      expect((await cartOf(token))['count'], 1);
      final ok = await placeOrder(token, cartOrder(cardId: card, expectedTotal: 14.90));
      expect(ok.statusCode, 201);
    });
  });

  // ------------------------------------------------------------- 015: Pix

  group('personalização 1.3.0 (023)', () {
    late String token;
    setUp(() async {
      token = await login();
      await clearCart(token);
    });

    Future<ContractResponse> addCustom(String product, Map<String, Object?> customization,
            {String size = 'M', int quantity = 1}) =>
        call('POST', '/me/cart/items',
            token: token,
            body: {'productId': product, 'size': size, 'quantity': quantity, 'customization': customization});

    List<String> rulesOf(ContractResponse r) => [
          for (final f in ((r.body!['error'] as Map)['details'] as Map)['fields'] as List) (f as Map)['rule'] as String,
        ];

    Map<String, dynamic> onlyLine(ContractResponse r) => (r.body!['lines'] as List).single as Map<String, dynamic>;

    test('regra 1: detalhe traz as opções; café sem leite → milk null', () async {
      final americano = await call('GET', '/products/p_americano', token: token);
      expect(americano.statusCode, 200);
      final a = americano.body!['customization'] as Map;
      expect(a['milk'], isNull);
      expect(a['noteMaxLength'], 100);
      expect(((a['sugar'] as Map)['options'] as List), hasLength(5));
      expect((a['sugar'] as Map)['defaultId'], 'sugar_normal');
      final mocha = (await call('GET', '/products/p_caffe_mocha', token: token)).body!['customization'] as Map;
      final milk = mocha['milk'] as Map;
      expect(milk['options'], hasLength(5));
      expect(milk['defaultId'], 'milk_whole');
      final oat = (milk['options'] as List).cast<Map>().firstWhere((o) => o['id'] == 'milk_oat');
      expect(oat['price'], 2.00);
      final shot = (mocha['extras'] as List).cast<Map>().firstWhere((e) => e['id'] == 'extra_shot');
      expect((shot['price'], shot['maxQuantity']), (3.00, 2));
    });

    test('regra 2: aveia + 2 doses → preço do tamanho + 2,00 + 6,00', () async {
      final r = await addCustom('p_caffe_mocha', {
        'milk': 'milk_oat',
        'extras': [
          {'id': 'extra_shot', 'quantity': 2},
        ],
      });
      expect(r.statusCode, 200);
      final line = onlyLine(r);
      expect(line['unitPrice'], 22.90);
      expect(line['lineTotal'], 22.90);
      final c = line['customization'] as Map;
      expect((c['sugar'], c['milk']), ('sugar_normal', 'milk_oat'));
      expect(c['extras'], [
        {'id': 'extra_shot', 'quantity': 2},
      ]);
    });

    test('regra 3: mesma personalização soma; observação diferente vira linha nova', () async {
      final custom = {'sugar': 'sugar_less', 'note': 'bem quente'};
      await addCustom('p_caffe_mocha', custom);
      final twice = await addCustom('p_caffe_mocha', {...custom, 'extras': <Object>[]});
      expect(onlyLine(twice)['quantity'], 2);
      final other = await addCustom('p_caffe_mocha', {'sugar': 'sugar_less', 'note': 'morno'});
      expect(other.body!['lines'], hasLength(2));
      final plain = await addToCart(token, 'p_caffe_mocha');
      expect(plain.body!['lines'], hasLength(3));
      final defaults = await addCustom('p_caffe_mocha', {'sugar': 'sugar_normal', 'milk': 'milk_whole'});
      expect(defaults.body!['lines'], hasLength(3));
    });

    test('regra 4: acima do limite → 422 invalid_customization (max_quantity)', () async {
      final r = await addCustom('p_caffe_mocha', {
        'extras': [
          {'id': 'extra_shot', 'quantity': 3},
        ],
      });
      expect((r.statusCode, code(r)), (422, 'invalid_customization'));
      expect(rulesOf(r), contains('max_quantity'));
      expect((await cartOf(token))['lines'], isEmpty);
    });

    test('regra 5: leite em café sem leite → not_allowed; extra que o café não aceita → not_offered', () async {
      final milk = await addCustom('p_americano', {'milk': 'milk_whole'});
      expect((milk.statusCode, code(milk)), (422, 'invalid_customization'));
      expect(rulesOf(milk), contains('not_allowed'));
      final extra = await addCustom('p_americano', {
        'extras': [
          {'id': 'extra_whipped', 'quantity': 1},
        ],
      });
      expect((extra.statusCode, code(extra)), (422, 'invalid_customization'));
      expect(rulesOf(extra), contains('not_offered'));
      final unknown = await addCustom('p_caffe_mocha', {'sugar': 'sugar_xyz'});
      expect(rulesOf(unknown), contains('not_offered'));
    });

    test('regra 6: observação limpa; 101 caracteres → too_long; só espaços → null', () async {
      final long = await addCustom('p_caffe_mocha', {'note': 'a' * 101});
      expect((long.statusCode, code(long)), (422, 'invalid_customization'));
      expect(rulesOf(long), contains('too_long'));
      final blank = await addCustom('p_caffe_mocha', {'note': '   '});
      expect((onlyLine(blank)['customization'] as Map)['note'], isNull);
      await clearCart(token);
      final clean = await addCustom('p_caffe_mocha', {'note': '  bem\nquente  '});
      expect((onlyLine(clean)['customization'] as Map)['note'], 'bem quente');
    });

    test('regra 7: PUT deixa a linha igual a outra → uma linha com a soma; outro carrinho → 404', () async {
      await addCustom('p_caffe_mocha', {'milk': 'milk_oat'});
      final both = await addToCart(token, 'p_caffe_mocha', quantity: 2);
      final lines = (both.body!['lines'] as List).cast<Map>();
      final plain = lines.firstWhere((l) => (l['customization'] as Map)['milk'] == 'milk_whole');
      final edited = await call('PUT', '/me/cart/items/${plain['lineId']}', token: token, body: {
        'size': 'M',
        'quantity': 2,
        'customization': {'milk': 'milk_oat'},
      });
      expect(edited.statusCode, 200);
      final line = onlyLine(edited);
      expect(line['quantity'], 3);
      expect(line['unitPrice'], 16.90);
      final missing = await call('PUT', '/me/cart/items/cl_inexistente', token: token, body: {
        'size': 'M',
        'quantity': 1,
        'customization': <String, Object?>{},
      });
      expect((missing.statusCode, code(missing)), (404, 'cart_line_not_found'));
      final bad = await call('PUT', '/me/cart/items/${line['lineId']}', token: token, body: {
        'size': 'M',
        'quantity': 1,
        'customization': {
          'extras': [
            {'id': 'extra_shot', 'quantity': 5},
          ],
        },
      });
      expect((bad.statusCode, code(bad)), (422, 'invalid_customization'));
    });

    test('regra 8: resumo na ordem leite · açúcar · extras · observação; tudo padrão → null', () async {
      final r = await addCustom('p_caffe_mocha', {
        'milk': 'milk_oat',
        'sugar': 'sugar_less',
        'extras': [
          {'id': 'extra_shot', 'quantity': 2},
        ],
        'note': 'bem quente',
      });
      expect(onlyLine(r)['customizationSummary'], 'Aveia · Pouco açúcar · +2 doses · Obs.: bem quente');
      await clearCart(token);
      final plain = await addToCart(token, 'p_caffe_mocha');
      expect(onlyLine(plain)['customizationSummary'], isNull);
    });
  });

  group('cartões 1.3.0 (011-A)', () {
    late String token;
    setUp(() async {
      final r = await call('POST', '/auth/register', body: newAccount());
      expect(r.statusCode, 201);
      token = r.body!['token'] as String;
    });

    /// Mês de Palmas (UTC−3), que é o relógio da validade.
    DateTime palmas() => DateTime.now().toUtc().subtract(const Duration(hours: 3));
    String expiry(DateTime d) => '${d.month.toString().padLeft(2, '0')}/${(d.year % 100).toString().padLeft(2, '0')}';
    final future = expiry(DateTime.utc(DateTime.now().year + 4, 12));

    Future<ContractResponse> create(String number, {String holder = 'Ana Souza', String? exp, String cvv = '123'}) =>
        call('POST', '/me/cards',
            token: token, body: {'number': number, 'holderName': holder, 'expiry': exp ?? future, 'cvv': cvv});

    List<(String, String)> fieldsOf(ContractResponse r) => [
          for (final f in ((r.body!['error'] as Map)['details'] as Map)['fields'] as List)
            ((f as Map)['field'] as String, f['rule'] as String),
        ];

    test('regra 1: Visa → 201 só mascarado, nome em maiúsculas; número e CVV não voltam', () async {
      final r = await create('4242 4242 4242 4242');
      expect(r.statusCode, 201);
      expect((r.body!['brand'], r.body!['last4'], r.body!['holderName']), ('visa', '4242', 'ANA SOUZA'));
      final raw = r.body.toString();
      expect(raw, isNot(contains('4242424242424242')));
      expect(raw, isNot(contains('123')));
    });

    test('regra 2: bandeiras Mastercard, Elo e outra', () async {
      expect((await create('5555-5555-5555-4444')).body!['brand'], 'mastercard');
      expect((await create('6362 9700 0045 7013')).body!['brand'], 'elo');
      expect((await create('3782 822463 10005')).body!['brand'], 'other');
    });

    test('regra 3: Luhn errado → 400 number/luhn', () async {
      final r = await create('4242 4242 4242 4241');
      expect((r.statusCode, code(r)), (400, 'validation_error'));
      expect(fieldsOf(r), contains(('number', 'luhn')));
    });

    test('regra 4: validade do mês atual vale; do mês anterior → 400 expiry/expired', () async {
      final now = palmas();
      expect((await create('4242 4242 4242 4242', exp: expiry(now))).statusCode, 201);
      final last = await create('5555 5555 5555 4444', exp: expiry(DateTime.utc(now.year, now.month - 1)));
      expect(last.statusCode, 400);
      expect(fieldsOf(last), contains(('expiry', 'expired')));
    });

    test('regra 5: CVV com 2 dígitos → 400 cvv', () async {
      final r = await create('4242 4242 4242 4242', cvv: '12');
      expect(r.statusCode, 400);
      expect(fieldsOf(r).map((f) => f.$1), contains('cvv'));
    });

    test('regra 6: mesmo cartão duas vezes → 409 card_duplicate; a lista fica com um', () async {
      expect((await create('4242 4242 4242 4242')).statusCode, 201);
      final again = await create('4242-4242-4242-4242', holder: 'Outra Pessoa');
      expect((again.statusCode, code(again)), (409, 'card_duplicate'));
      final list = await call('GET', '/me/cards', token: token);
      expect(list.body!['items'], hasLength(1));
    });

    test('regra 7: sexto cartão → 422 card_limit', () async {
      for (var i = 0; i < 5; i++) {
        final r = await create('4242 4242 4242 4242', exp: expiry(DateTime.utc(DateTime.now().year + 1 + i, 6)));
        expect(r.statusCode, 201);
      }
      final sixth = await create('5555 5555 5555 4444');
      expect((sixth.statusCode, code(sixth)), (422, 'card_limit'));
    });

    test('regra 8: o cartão de uma conta não aparece na outra', () async {
      await create('5555 5555 5555 4444');
      final ana = await login();
      final items = ((await call('GET', '/me/cards', token: ana)).body!['items'] as List).cast<Map>();
      expect(items.any((c) => c['last4'] == '4444'), isFalse);
    });
  });

  group('cupons 1.3.0 (022-A)', () {
    late String token;
    setUp(() async {
      token = await login();
      await clearCart(token);
      await call('DELETE', '/me/cart/coupon', token: token);
    });

    Future<ContractResponse> apply(String code, {String? as, String? deliveryType}) => call('PUT', '/me/cart/coupon',
        token: as ?? token, query: {if (deliveryType != null) 'deliveryType': deliveryType}, body: {'code': code});

    Map<String, dynamic> couponOf(ContractResponse r) => r.body!['coupon'] as Map<String, dynamic>;
    num totalOf(ContractResponse r) => (r.body!['summary'] as Map)['total'] as num;

    Future<String> newToken() async {
      final r = await call('POST', '/auth/register', body: newAccount());
      expect(r.statusCode, 201);
      return r.body!['token'] as String;
    }

    Future<String> cardFor(String t) async {
      final r = await call('POST', '/me/cards',
          token: t, body: {'number': '4242 4242 4242 4242', 'holderName': 'Joana Prado', 'expiry': '12/40', 'cvv': '123'});
      expect(r.statusCode, 201);
      return r.body!['id'] as String;
    }

    List<String> walletCodes(ContractResponse r) => [for (final c in r.body!['items'] as List) (c as Map)['code'] as String];

    test('regra 1: 2 Caffe Mocha M + CAFE10 → 2,98 de desconto e total recalculado', () async {
      await addToCart(token, 'p_caffe_mocha', quantity: 2);
      final r = await apply('CAFE10');
      expect(r.statusCode, 200);
      expect(couponOf(r), {'code': 'CAFE10', 'amount': 2.98, 'label': 'Desconto (CAFE10)'});
      expect((r.body!['summary'] as Map)['coupon'], couponOf(r));
      final s = r.body!['summary'] as Map;
      expect(totalOf(r), closeTo(29.80 + (s['deliveryFee'] as num) - 2.98, 0.001));
    });

    test('regra 2: " cafe10 " é aplicado como CAFE10', () async {
      await addToCart(token, 'p_caffe_mocha', quantity: 2);
      expect(couponOf(await apply(' cafe10 '))['code'], 'CAFE10');
    });

    test('regra 3: abaixo do mínimo, o cupom sai com o aviso coupon_removed', () async {
      await addToCart(token, 'p_caffe_mocha', quantity: 2);
      final applied = await apply('CAFE10');
      final lineId = ((applied.body!['lines'] as List).single as Map)['lineId'];
      final r = await call('PATCH', '/me/cart/items/$lineId', token: token, body: {'quantity': 1});
      expect(r.statusCode, 200);
      expect(r.body!['coupon'], isNull);
      final notices = (r.body!['notices'] as List).cast<Map>();
      expect(notices.map((n) => n['code']), contains('coupon_removed'));
      expect(notices.firstWhere((n) => n['code'] == 'coupon_removed')['message'],
          'O cupom CAFE10 saiu: o pedido ficou abaixo de R\$ 20,00.');
    });

    test('regra 4: VENCIDO, EMBREVE, NAOEXISTE e BEMVINDO10 de outra conta', () async {
      await addToCart(token, 'p_caffe_mocha', quantity: 2);
      final expired = await apply('VENCIDO');
      expect((expired.statusCode, code(expired)), (422, 'coupon_expired'));
      final soon = await apply('EMBREVE');
      expect((soon.statusCode, code(soon)), (422, 'coupon_not_started'));
      expect((soon.body!['error'] as Map)['message'], matches(RegExp(r'^Este cupom vale a partir de \d\d/\d\d\.$')));
      expect(code(await apply('NAOEXISTE')), 'coupon_not_found');
      expect(code(await apply('BEMVINDO10')), 'coupon_not_found');
      expect((await cartOf(token))['coupon'], isNull);
    });

    test('regra 5: LEVE2 só com Americano → coupon_no_products; com Caffe Mocha, 50% só nele', () async {
      await addToCart(token, 'p_americano');
      expect(code(await apply('LEVE2')), 'coupon_no_products');
      await addToCart(token, 'p_caffe_mocha');
      expect(couponOf(await apply('LEVE2'))['amount'], 7.45);
    });

    test('regra 6: MENOS5 com entrega → a taxa não é reduzida', () async {
      await addToCart(token, 'p_caffe_mocha', quantity: 2);
      final r = await apply('MENOS5', deliveryType: 'deliver');
      final s = r.body!['summary'] as Map;
      expect(couponOf(r)['amount'], 5.0);
      expect(s['total'], closeTo((s['subtotal'] as num) + (s['deliveryFee'] as num) - 5, 0.001));
    });

    test('regra 7: aplicar outro cupom troca o atual', () async {
      await addToCart(token, 'p_caffe_mocha', quantity: 2);
      await apply('CAFE10');
      expect(couponOf(await apply('MENOS5'))['code'], 'MENOS5');
    });

    test('regra 8: recusado mantém o cupom; aprovado o consome', () async {
      final t = await newToken();
      final card = await cardFor(t);
      await addToCart(t, 'p_mocha_fusi', quantity: 3);
      expect((await apply('CAFE10', as: t)).statusCode, 200);
      final declined = await placeOrder(t, cartOrder(cardId: card));
      expect(declined.statusCode, 201);
      expect(((await cartOf(t))['coupon'] as Map)['code'], 'CAFE10');
      expect(walletCodes(await call('GET', '/me/coupons', token: t)), contains('CAFE10'));

      await clearCart(t);
      await addToCart(t, 'p_caffe_mocha', quantity: 2);
      expect((await apply('CAFE10', as: t)).statusCode, 200);
      final paid = await placeOrder(t, cartOrder(cardId: card));
      expect(paid.statusCode, 201);
      expect(((paid.body!['summary'] as Map)['coupon'] as Map)['code'], 'CAFE10');
      expect(walletCodes(await call('GET', '/me/coupons', token: t)), isNot(contains('CAFE10')));
      await addToCart(t, 'p_caffe_mocha', quantity: 2);
      expect(code(await apply('CAFE10', as: t)), 'coupon_already_used');
    });

    test('regra 9: dois pedidos ao mesmo tempo com o mesmo cupom → só um é criado', () async {
      final t = await newToken();
      final card = await cardFor(t);
      await addToCart(t, 'p_caffe_mocha', quantity: 2);
      expect((await apply('MENOS5', as: t)).statusCode, 200);
      final both = await Future.wait([
        placeOrder(t, cartOrder(cardId: card)),
        placeOrder(t, cartOrder(cardId: card)),
      ]);
      expect(both.where((r) => r.statusCode == 201), hasLength(1));
      final other = both.firstWhere((r) => r.statusCode != 201);
      expect(['coupon_already_used', 'empty_cart', 'total_changed', 'pending_payment'], contains(code(other)));
    });

    test('regra 10 e 11: conta nova tem BEMVINDO10; 10 códigos inválidos bloqueiam, a carteira ainda vale', () async {
      final t = await newToken();
      final wallet = await call('GET', '/me/coupons', token: t);
      expect(wallet.statusCode, 200);
      final welcome = (wallet.body!['items'] as List).cast<Map>().singleWhere((c) => c['code'] == 'BEMVINDO10');
      expect((welcome['origin'], welcome['status']), ('welcome', 'available'));
      final days = DateTime.parse(welcome['expiresAt'] as String).difference(DateTime.now().toUtc()).inHours / 24;
      expect(days, inInclusiveRange(29, 30.1));

      await addToCart(t, 'p_caffe_mocha', quantity: 2);
      for (var i = 0; i < 10; i++) {
        expect(code(await apply('NAOEXISTE$i', as: t)), 'coupon_not_found');
      }
      final locked = await apply('NAOEXISTE', as: t);
      expect((locked.statusCode, code(locked)), (429, 'too_many_attempts'));
      expect(couponOf(await apply('BEMVINDO10', as: t))['code'], 'BEMVINDO10');
    });

    test('regra 12: promoções ativas com cupom; salvar duas vezes → 200 e isSaved', () async {
      final t = await newToken();
      final list = await call('GET', '/promotions', token: t);
      expect(list.statusCode, 200);
      final items = (list.body!['items'] as List).cast<Map>();
      expect(items.first['couponCode'], 'LEVE2');
      expect(items.every((p) => (p['couponCode'] as String).isNotEmpty), isTrue);
      expect(items.map((p) => p['couponCode']), isNot(contains('VENCIDO')));
      final products = await call('GET', '/promotions/${items.first['id']}/products', token: t);
      expect([for (final p in products.body!['items'] as List) (p as Map)['id']], ['p_caffe_mocha', 'p_flat_white']);
      expect((await call('PUT', '/me/coupons/LEVE2', token: t)).statusCode, 200);
      final again = await call('PUT', '/me/coupons/LEVE2', token: t);
      expect((again.statusCode, again.body!['origin']), (200, 'promotion'));
      final after = (await call('GET', '/promotions', token: t)).body!['items'] as List;
      expect((after.first as Map)['isSaved'], isTrue);
      expect(code(await call('GET', '/promotions/promo_nada/products', token: t)), 'promotion_not_found');
    });
  });

  group('pix 1.3.0 (015)', () {
    late String token;
    setUp(() async {
      token = await login();
      await clearCart(token);
    });

    Future<ContractResponse> pixOrder([String product = 'p_caffe_mocha', String? idempotencyKey]) async {
      await addToCart(token, product);
      return placeOrder(token, cartOrder(payment: 'pix'), idempotencyKey);
    }

    Future<Map<String, dynamic>> pixOf(String orderId, [String? as]) async {
      final r = await call('GET', '/orders/$orderId/pix', token: as ?? token);
      expect(r.statusCode, 200);
      return r.body!;
    }

    /// Espera a cobrança sair de `awaiting` (até 2 s; o atalho já responde decidido).
    Future<Map<String, dynamic>> settled(String orderId) async {
      final settle = await call('POST', '/demo/orders/$orderId/pix/settle', token: await admin());
      expect(settle.statusCode, 200);
      var pix = settle.body!;
      for (var i = 0; i < 20 && pix['status'] == 'awaiting'; i++) {
        await Future<void>.delayed(const Duration(milliseconds: 100));
        await target.runJobs?.call();
        pix = await pixOf(orderId);
      }
      return pix;
    }

    test('regra 1: Pix → 201 aguardando, BR Code com CRC certo e QR quadrado', () async {
      final r = await pixOrder();
      expect(r.statusCode, 201);
      expect(r.body!['status'], 'awaiting_payment');
      expect((r.body!['payment'] as Map)['status'], 'pending');
      final pix = r.body!['pix'] as Map;
      final code = pix['code'] as String;
      expect(code, startsWith('000201'));
      expect(RegExp(r'6304[0-9A-F]{4}$').hasMatch(code), isTrue, reason: code);
      expect(code.substring(code.length - 4), pixCrc16(code.substring(0, code.length - 4)));
      expect(code, contains('.invalid'));
      final qr = pix['qr'] as Map;
      expect((qr['rows'] as List).length, qr['size']);
      expect(((qr['rows'] as List).first as String).length, qr['size']);
      expect((pix['status'], pix['isDemo'], pix['amount']), ('awaiting', true, 14.90));
    });

    test('regra 2: a mesma chave duas vezes → o mesmo pedido e o mesmo código', () async {
      final k = key();
      final first = await pixOrder('p_caffe_mocha', k);
      final second = await placeOrder(token, cartOrder(payment: 'pix'), k);
      expect(second.body!['id'], first.body!['id']);
      expect((second.body!['pix'] as Map)['code'], (first.body!['pix'] as Map)['code']);
    });

    test('regra 3: GET duas vezes não muda nada e o tempo não aumenta', () async {
      final id = (await pixOrder()).body!['id'] as String;
      final a = await pixOf(id);
      final b = await pixOf(id);
      expect((b['status'], b['code']), (a['status'], a['code']));
      expect(b['secondsLeft'] as int, lessThanOrEqualTo(a['secondsLeft'] as int));
      final order = await call('GET', '/orders/$id', token: token);
      expect(order.body!['status'], 'awaiting_payment');
    });

    test('regra 4: "sempre aprova" + atalho → paid, placed e carrinho vazio', () async {
      final id = (await pixOrder('p_caffe_mocha')).body!['id'] as String;
      final pix = await settled(id);
      expect(pix['status'], 'paid');
      expect(pix['secondsLeft'], 0);
      final order = await call('GET', '/orders/$id', token: token);
      expect(order.body!['status'], 'placed');
      expect((order.body!['payment'] as Map)['status'], 'approved');
      expect((await cartOf(token))['lines'], isEmpty);
    });

    test('regra 5: "sempre recusa" + atalho → declined, not_paid e carrinho intacto', () async {
      final id = (await pixOrder('p_mocha_fusi')).body!['id'] as String;
      final pix = await settled(id);
      expect(pix['status'], 'declined');
      final order = await call('GET', '/orders/$id', token: token);
      expect(order.body!['status'], 'not_paid');
      expect((order.body!['payment'] as Map)['status'], 'declined');
      expect((await cartOf(token))['count'], 1);
      final again = await call('POST', '/demo/orders/$id/pix/settle', token: await admin());
      expect((again.statusCode, code(again)), (409, 'pix_not_awaiting'));
    });

    test('regra 6: cancelar → cancelled; repetir → o mesmo; gerar novo → 409 pix_not_renewable', () async {
      final id = (await pixOrder()).body!['id'] as String;
      final first = await call('POST', '/orders/$id/pix/cancel', token: token);
      expect((first.statusCode, first.body!['status']), (200, 'cancelled'));
      final second = await call('POST', '/orders/$id/pix/cancel', token: token);
      expect((second.statusCode, second.body!['status']), (200, 'cancelled'));
      final order = await call('GET', '/orders/$id', token: token);
      expect((order.body!['status'], (order.body!['payment'] as Map)['status']), ('not_paid', 'cancelled'));
      final renew = await call('POST', '/orders/$id/pix/renew', token: token);
      expect((renew.statusCode, code(renew)), (409, 'pix_not_renewable'));
      expect((await cartOf(token))['pendingPayment'], isNull);
    });

    test('regra 7: prazo vencido → expired; gerar novo → outro código, aguardando e prazo cheio', () async {
      final created = await pixOrder();
      final id = created.body!['id'] as String;
      final before = created.body!['pix'] as Map;
      target.advanceClock!(Duration(seconds: (before['secondsLeft'] as int) + 1));
      await target.runJobs!();
      final expired = await pixOf(id);
      expect((expired['status'], expired['secondsLeft']), ('expired', 0));
      final order = await call('GET', '/orders/$id', token: token);
      expect((order.body!['payment'] as Map)['status'], 'expired');
      final renew = await call('POST', '/orders/$id/pix/renew', token: token);
      expect(renew.statusCode, 201);
      expect(renew.body!['status'], 'awaiting');
      expect(renew.body!['code'], isNot(before['code']));
      expect(renew.body!['secondsLeft'], greaterThanOrEqualTo((before['secondsLeft'] as int) - 1));
      final reread = await call('GET', '/orders/$id', token: token);
      expect(reread.body!['status'], 'awaiting_payment');
    }, skip: target.advanceClock == null || target.runJobs == null ? 'sem relógio nem tarefas do alvo' : false);

    test('regra 8: pedido de outra conta → 404 order_not_found em todas as rotas', () async {
      final id = (await pixOrder()).body!['id'] as String;
      final other = await target.otherUserToken!();
      for (final (method, path) in [
        ('GET', '/orders/$id/pix'),
        ('POST', '/orders/$id/pix/renew'),
        ('POST', '/orders/$id/pix/cancel'),
      ]) {
        final r = await call(method, path, token: other);
        expect((r.statusCode, code(r)), (404, 'order_not_found'), reason: '$method $path');
      }
      // 1.6.0 (024): o atalho de demonstração é só do ADM.
      final demo = await call('POST', '/demo/orders/$id/pix/settle', token: other);
      expect((demo.statusCode, code(demo)), (403, 'forbidden'));
      expect((await pixOf(id))['status'], 'awaiting');
    }, skip: target.otherUserToken == null ? 'sem segundo cliente' : false);

    test('regra 9: Pix valendo aparece no carrinho e bloqueia outro pedido (409 pending_payment)', () async {
      final id = (await pixOrder()).body!['id'] as String;
      final cart = await cartOf(token);
      expect((cart['pendingPayment'] as Map)['orderId'], id);
      expect((cart['pendingPayment'] as Map)['method'], 'pix');
      final again = await placeOrder(token, cartOrder(cardId: await firstCardId(token)));
      expect((again.statusCode, code(again)), (409, 'pending_payment'));
      expect(((again.body!['error'] as Map)['details'] as Map)['orderId'], id);
    });

    test('pedido sem Pix → 404 pix_not_found', () async {
      final r = await placeOrder(token, deliverOrder());
      final pix = await call('GET', '/orders/${r.body!['id']}/pix', token: token);
      expect((pix.statusCode, code(pix)), (404, 'pix_not_found'));
    });

    test('atalho com o modo de demonstração desligado → 403 demo_disabled', () async {
      final id = (await pixOrder()).body!['id'] as String;
      final r = await call('POST', '/demo/orders/$id/pix/settle', token: await admin(), client: target.makeDemoOffClient!());
      expect((r.statusCode, code(r)), (403, 'demo_disabled'));
    }, skip: target.makeDemoOffClient == null ? 'sem cliente com o demo desligado' : false);
  });

  // ------------------------------------------------------------------ onda 5 (1.4.0)

  /// Distância (m) de um ponto até a linha, projeção plana local (igual à do servidor).
  double distanceToLine(Map p, List line) {
    double best = double.infinity;
    final k = cos((p['lat'] as num) * pi / 180);
    for (var i = 1; i < line.length; i++) {
      final a = line[i - 1] as Map, b = line[i] as Map;
      final ax = ((a['lng'] as num) - (p['lng'] as num)) * k, ay = (a['lat'] as num) - (p['lat'] as num);
      final bx = ((b['lng'] as num) - (p['lng'] as num)) * k, by = (b['lat'] as num) - (p['lat'] as num);
      final dx = bx - ax, dy = by - ay;
      final len2 = dx * dx + dy * dy;
      final t = (len2 == 0 ? 0.0 : -(ax * dx + ay * dy) / len2).clamp(0.0, 1.0);
      final cx = ax + dx * t, cy = ay + dy * t;
      final d = sqrt(cx * cx + cy * cy) * (pi / 180) * 6371000;
      if (d < best) best = d;
    }
    return best;
  }

  group('mapa 1.4.0 (008)', () {
    late String token;
    setUp(() async => token = await login());

    Future<Map<String, dynamic>> mapOf(String id) async {
      final r = await call('GET', '/orders/$id/map', token: token);
      expect(r.statusCode, 200);
      return r.body!;
    }

    test('regras 1, 6 e 7: trajeto da loja ao destino, estável e no plano B sem imagens', () async {
      final id = (await placeOrder(token, deliverOrder())).body!['id'] as String;
      final map = await mapOf(id);
      final route = map['route'] as Map;
      final points = route['points'] as List;
      expect(points.length, greaterThanOrEqualTo(2));
      expect(points.first, map['store']);
      expect(points.last, map['destination']);
      expect(route['distanceMeters'] as int, greaterThan(0));
      expect((map['source'], map['tileUrl'], map['attribution']), ('fallback', null, null));
      expect(map['stageLabel'], isNotEmpty);
      final again = await mapOf(id);
      expect(again['route'], map['route']);
    });

    test('regra 2: retirada só com a loja', () async {
      final id = (await placeOrder(token, {
        'deliveryType': 'pick_up',
        'paymentMethod': 'debit',
        'items': [
          {'productId': 'p_flat_white', 'size': 'S', 'quantity': 1},
        ],
      }))
          .body!['id'] as String;
      final map = await mapOf(id);
      expect((map['destination'], map['route'], map['courier']), (null, null, null));
      expect(map['deliveryType'], 'pick_up');
    });

    test('regras 3 e 4: entregador sobre o trajeto; na loja antes de sair, no destino ao chegar', () async {
      final id = (await placeOrder(token, deliverOrder())).body!['id'] as String;
      var map = await mapOf(id);
      final line = (map['route'] as Map)['points'] as List;
      expect((map['courier'] as Map)['position'], map['store']);
      for (var i = 0; i < 6; i++) {
        final adv = await call('POST', '/demo/orders/$id/advance', token: await admin());
        map = await mapOf(id);
        final courier = map['courier'] as Map?;
        if (courier == null) continue;
        expect(distanceToLine(courier['position'] as Map, line), lessThan(1), reason: '${adv.body!['status']}');
        if (const {'placed', 'preparing', 'awaiting_courier'}.contains(map['stage'])) {
          expect(courier['position'], map['store']);
        }
      }
      expect(const {'delivered', 'at_door', 'completed'}, contains(map['stage']));
      expect((map['courier'] as Map)['position'], map['destination']);
      expect(map['etaMinutes'], isNull);
    });

    test('regra 5: pedido de outra conta → 404 order_not_found', () async {
      final id = (await placeOrder(token, deliverOrder())).body!['id'] as String;
      final other = await target.otherUserToken!();
      final r = await call('GET', '/orders/$id/map', token: other);
      expect((r.statusCode, code(r)), (404, 'order_not_found'));
    }, skip: target.otherUserToken == null ? 'sem outra conta' : false);
  });
  group('endereço 1.4.0 (014-B)', () {
    late String token;
    setUp(() async => token = await login());

    Map<String, dynamic> address() =>
        {'cep': '77006-002', 'street': 'Alameda 5', 'district': 'Plano Diretor Norte', 'block': 'Quadra 104 Norte', 'lot': '10'};
    bool inPalmas(Map p) =>
        (p['lat'] as num) > -10.6 && (p['lat'] as num) < -9.9 && (p['lng'] as num) > -48.6 && (p['lng'] as num) < -48.0;

    test('regra 1: locate devolve um ponto em Palmas, sem gravar nada', () async {
      final r = await call('POST', '/me/address/locate', token: token, body: address());
      expect(r.statusCode, 200);
      expect(inPalmas(r.body!['point'] as Map), isTrue);
      expect(r.body!['found'], isA<bool>());
    });

    test('regras 2 e 3: preview até um ponto em Palmas; Paraíso → 422 outside_service_area', () async {
      const point = {'lat': -10.1789, 'lng': -48.3276};
      final r = await call('POST', '/me/address/preview', token: token, body: {'point': point});
      expect(r.statusCode, 200);
      final points = (r.body!['route'] as Map)['points'] as List;
      expect((points.first as Map)['lat'], closeTo(-10.1845, 1e-4));
      expect((points.last as Map)['lat'], closeTo(-10.1789, 1e-4));
      expect(r.body!['deliveryFee'] as num, greaterThan(0));
      final out = await call('POST', '/me/address/preview', token: token, body: {
        'point': {'lat': -10.1757, 'lng': -48.8823},
      });
      expect((out.statusCode, code(out)), (422, 'outside_service_area'));
      final bad = await call('POST', '/me/address/preview', token: token, body: {'point': 'x'});
      expect(bad.statusCode, 400);
    });

    test('regras 4 e 5: PUT com ponto → confirmed e o mesmo ponto no /me; sem ponto → pending', () async {
      const point = {'lat': -10.1792, 'lng': -48.3281};
      final saved = await call('PUT', '/me/address', token: token, body: {...address(), 'point': point});
      expect((saved.statusCode, saved.body!['pointStatus']), (200, 'confirmed'));
      final me = await call('GET', '/me', token: token);
      final p = (me.body!['deliveryAddress'] as Map)['point'] as Map;
      expect(((p['lat'] as num).toDouble(), (p['lng'] as num).toDouble()), (-10.1792, -48.3281));
      final pending = await call('PUT', '/me/address', token: token, body: address());
      expect((pending.body!['pointStatus'], pending.body!['point']), ('pending', null));
    });
  });

  group('detalhamento 1.4.0 (016)', () {
    late String token;
    setUp(() async => token = await login());

    Future<String> atDoor() async {
      final id = (await placeOrder(token, deliverOrder())).body!['id'] as String;
      for (var i = 0; i < 4; i++) {
        await call('POST', '/demo/orders/$id/advance', token: await admin());
      }
      return id;
    }

    Future<Map<String, dynamic>> courier(String id, String mark) async {
      final r = await call('POST', '/demo/orders/$id/courier', token: await admin(), body: {'mark': mark});
      expect(r.statusCode, 200, reason: '$mark: ${r.body}');
      return r.body!;
    }

    test('regras 3 e 4: "Recebi" na porta → delivered (idempotente); entregador confirma → completed', () async {
      final id = await atDoor();
      final r = await call('POST', '/orders/$id/received', token: token);
      expect((r.statusCode, r.body!['status'], (r.body!['delivery'] as Map)['customerConfirmed']), (200, 'delivered', true));
      final again = await call('POST', '/orders/$id/received', token: token);
      expect(again.body!['status'], 'delivered');
      expect((await courier(id, 'delivered'))['status'], 'completed');
    });

    test('regra 5: ausente sem "Recebi" → na porta com aviso; nova tentativa → on_the_way', () async {
      final id = await atDoor();
      final absent = await courier(id, 'absent');
      expect((absent['status'], (absent['delivery'] as Map)['notice']), ('at_door', 'absent_retry'));
      final retry = await call('POST', '/demo/orders/$id/review', token: await admin(), body: {'decision': 'retry'});
      expect((retry.body!['status'], (retry.body!['delivery'] as Map)['notice']), ('on_the_way', null));
    });

    test('regra 6: "Recebi" e depois ausente → o cliente continua vendo entregue, sem aviso', () async {
      final id = await atDoor();
      await call('POST', '/orders/$id/received', token: token);
      final r = await courier(id, 'absent');
      final d = r['delivery'] as Map;
      expect((r['status'], d['courierDelivered'], d['notice']), ('delivered', false, null));
    });

    test('regra 7: recusado → cancelado (refused) com reembolso processing', () async {
      final id = await atDoor();
      final r = await courier(id, 'refused');
      final c = r['cancellation'] as Map;
      expect((r['status'], c['reason']), ('cancelled', 'refused'));
      expect((c['refund'] as Map)['status'], 'processing');
      expect((c['refund'] as Map)['retainedDeliveryFee'] as num, greaterThan(0));
    });

    test('regra 8: prazos pela varredura (61 min → delivered; mais 61 → completed)', () async {
      final id = await atDoor();
      final at = DateTime.parse(((await call('GET', '/orders/$id', token: token)).body!['delivery'] as Map)['atDoorAt'] as String);
      await call('POST', '/demo/deliveries/sweep', token: await admin(), body: {'now': at.add(const Duration(minutes: 61)).toIso8601String()});
      expect((await call('GET', '/orders/$id', token: token)).body!['status'], 'delivered');
      final s = await call('POST', '/demo/deliveries/sweep', token: await admin(),
          body: {'now': at.add(const Duration(minutes: 123)).toIso8601String()});
      expect(s.statusCode, 200);
      expect((await call('GET', '/orders/$id', token: token)).body!['status'], 'completed');
    });

    test('regra 9: "Recebi" fora da porta → 409 invalid_order_state', () async {
      final id = (await placeOrder(token, deliverOrder())).body!['id'] as String;
      final r = await call('POST', '/orders/$id/received', token: token);
      expect((r.statusCode, code(r)), (409, 'invalid_order_state'));
    });

    test('regra 10: pedido de outra conta → 404 em GET, received e door-seen', () async {
      final id = await atDoor();
      final other = await target.otherUserToken!();
      for (final (m, p) in [('GET', '/orders/$id'), ('POST', '/orders/$id/received'), ('POST', '/orders/$id/door-seen')]) {
        final r = await call(m, p, token: other);
        expect((r.statusCode, code(r)), (404, 'order_not_found'), reason: p);
      }
      expect((await call('POST', '/orders/$id/door-seen', token: token)).statusCode, 204);
      expect(((await call('GET', '/orders/$id', token: token)).body!['delivery'] as Map)['doorSeen'], isTrue);
    });

    test('regra 11: itens com o ml do momento da compra', () async {
      final r = await placeOrder(token, deliverOrder());
      final item = (r.body!['items'] as List).first as Map;
      expect(item['sizeMl'], isA<int>());
      expect(item.containsKey('customizationSummary'), isTrue);
      expect((r.body!['delivery'] as Map)['customerConfirmed'], isFalse);
      expect(r.body!['cancellation'], isNull);
    });
  });

  group('cancelamento 1.4.0 (017)', () {
    late String token;
    setUp(() async => token = await login());

    Future<String> placed({bool pickUp = false, int advance = 0}) async {
      final body = deliverOrder();
      if (pickUp) {
        body['deliveryType'] = 'pick_up';
        body.remove('address');
      }
      final id = (await placeOrder(token, body)).body!['id'] as String;
      for (var i = 0; i < advance; i++) {
        await call('POST', '/demo/orders/$id/advance', token: await admin());
      }
      return id;
    }

    Future<Map<String, dynamic>> quote(String id) async => (await call('GET', '/orders/$id/cancellation', token: token)).body!;

    test('regras 1 e 2: prévia antes do preparo (100%) e na preparação (90%)', () async {
      final id = await placed();
      final q = await quote(id);
      final order = (await call('GET', '/orders/$id', token: token)).body!;
      final s = order['summary'] as Map;
      final products = ((s['total'] as num) - (s['deliveryFee'] as num));
      expect((q['allowed'], q['retainedCancellationFee']), (true, 0));
      expect(q['refundAmount'] as num, closeTo(products, 0.001));
      expect(q['retainedDeliveryFee'] as num, closeTo(s['deliveryFee'] as num, 0.001));
      await call('POST', '/demo/orders/$id/advance', token: await admin());
      final q2 = await quote(id);
      expect(q2['refundAmount'] as num, closeTo(products - (q2['retainedCancellationFee'] as num), 0.001));
      expect(q2['retainedCancellationFee'] as num, closeTo(products * 0.1, 0.011));
    });

    test('regra 3: retirada em preparação → 90%, sem taxa de entrega', () async {
      final q = await quote(await placed(pickUp: true, advance: 1));
      expect((q['allowed'], q['retainedDeliveryFee']), (true, 0));
      expect(q['retainedCancellationFee'] as num, greaterThan(0));
    });

    test('regra 4: depois de sair → allowed false e 409 cancel_not_allowed', () async {
      final id = await placed(advance: 3);
      final q = await quote(id);
      expect((q['allowed'], q['reason']), (false, 'already_out'));
      final r = await call('POST', '/orders/$id/cancel', token: token);
      expect((r.statusCode, code(r)), (409, 'cancel_not_allowed'));
      final pickUp = await placed(pickUp: true, advance: 2);
      expect((await quote(pickUp))['allowed'], isFalse);
    });

    test('regras 5, 6 e 7: cancelar duas vezes; reembolso só depois de available; mesma chave', () async {
      final id = await placed();
      final first = await call('POST', '/orders/$id/cancel', token: token);
      final again = await call('POST', '/orders/$id/cancel', token: token);
      expect((first.statusCode, again.statusCode, again.body!['status']), (200, 200, 'cancelled'));
      expect(((again.body!['cancellation'] as Map)['refund'] as Map)['status'], 'processing');
      final early = await call('POST', '/orders/$id/refund', token: token, headers: {'Idempotency-Key': key()});
      expect((early.statusCode, code(early)), (409, 'refund_not_available'));
      final settled = await call('POST', '/demo/orders/$id/cancellation/settle', token: await admin());
      expect(((settled.body!['cancellation'] as Map)['refund'] as Map)['status'], 'available');
      final k = key();
      final r1 = await call('POST', '/orders/$id/refund', token: token, headers: {'Idempotency-Key': k});
      final r2 = await call('POST', '/orders/$id/refund', token: token, headers: {'Idempotency-Key': k});
      expect(r1.statusCode, 200);
      expect(((r2.body!['cancellation'] as Map)['refund'] as Map)['status'], 'refunded');
      final noKey = await call('POST', '/orders/$id/refund', token: token);
      expect(noKey.statusCode, 400);
    });

    test('regras 8 e 9: carrinho com a taxa; políticas com "10%"', () async {
      final cart = await call('GET', '/me/cart', token: token);
      expect(cart.body!['cancellationFeePercent'], 10);
      final legal = await call('GET', '/legal/cancellation');
      expect((legal.statusCode, legal.body!['type']), (200, 'cancellation'));
      expect(legal.body!['body'] as String, contains('10%'));
    });

    test('regra 10: pedido de outra conta → 404 nas três rotas', () async {
      final id = await placed();
      final other = await target.otherUserToken!();
      for (final (m, p) in [('GET', '/orders/$id/cancellation'), ('POST', '/orders/$id/cancel'), ('POST', '/orders/$id/refund')]) {
        final r = await call(m, p, token: other, headers: {'Idempotency-Key': key()});
        expect((r.statusCode, code(r)), (404, 'order_not_found'), reason: p);
      }
    });
  });

  group('documentos 1.4.0 (018)', () {
    late String token;
    setUp(() async => token = await login());

    bool keyValid(String key) {
      var sum = 0;
      var weight = 2;
      for (var i = 42; i >= 0; i--) {
        sum += int.parse(key[i]) * weight;
        weight = weight == 9 ? 2 : weight + 1;
      }
      final rest = sum % 11;
      return (rest < 2 ? 0 : 11 - rest) == int.parse(key[43]);
    }

    String text(ContractResponse r) => latin1.decode(r.bytes ?? const []);

    Future<String> approved([String? t]) async =>
        (await placeOrder(t ?? token, deliverOrder())).body!['id'] as String;

    test('regras 1, 2 e 3: nota emitida com chave válida; PDF e XML; mesmo número e chave', () async {
      final id = await approved();
      final nf = await call('GET', '/orders/$id/invoice', token: token);
      expect((nf.statusCode, nf.body!['status']), (200, 'issued'));
      final key = nf.body!['accessKey'] as String;
      expect(RegExp(r'^\d{44}$').hasMatch(key) && keyValid(key), isTrue);
      final receipt = await call('GET', '/orders/$id/receipt', token: token);
      final pdf = await call('GET', '/orders/$id/invoice/pdf', token: token);
      final xml = await call('GET', '/orders/$id/invoice/xml', token: token);
      expect((receipt.statusCode, pdf.statusCode, xml.statusCode), (200, 200, 200));
      expect(text(receipt), startsWith('%PDF-'));
      expect(text(pdf), startsWith('%PDF-'));
      final x = utf8.decode(xml.bytes!);
      expect(x, contains('<tpAmb>2</tpAmb>'));
      expect(x, contains('SEM VALOR FISCAL'));
      final again = await call('GET', '/orders/$id/invoice', token: token);
      expect((again.body!['number'], again.body!['accessKey']), (nf.body!['number'], key));
      expect(((await call('GET', '/orders/$id', token: token)).body!['invoice'] as Map)['status'], 'issued');
    });

    test('regra 4: pagamento recusado → 409 receipt_not_available', () async {
      await addToCart(token, 'p_mocha_fusi');
      final r = await placeOrder(token, cartOrder(payment: 'debit', cardId: await firstCardId(token)));
      final id = r.body!['id'] as String;
      final receipt = await call('GET', '/orders/$id/receipt', token: token);
      expect((receipt.statusCode, code(receipt)), (409, 'receipt_not_available'));
      final nf = await call('GET', '/orders/$id/invoice', token: token);
      expect((nf.statusCode, code(nf)), (409, 'receipt_not_available'));
    });

    test('regra 5: cancelado depois da emissão → nota cancelada; arquivos com "CANCELAD"', () async {
      final id = await approved();
      await call('GET', '/orders/$id/invoice', token: token);
      await call('POST', '/orders/$id/cancel', token: token);
      final nf = await call('GET', '/orders/$id/invoice', token: token);
      expect(nf.body!['status'], 'cancelled');
      expect(text(await call('GET', '/orders/$id/invoice/pdf', token: token)), contains('CANCELAD'));
      expect(text(await call('GET', '/orders/$id/receipt', token: token)), contains('CANCELAD'));
    });

    test('regra 6: nome com <script> e & → XML escapado', () async {
      final account = {...newAccount(), 'name': 'Ana <script>alert(1)</script> & Cia'};
      final reg = await call('POST', '/auth/register', body: account);
      expect(reg.statusCode, anyOf(200, 201));
      final t = reg.body!['token'] as String;
      final id = await approved(t);
      final x = utf8.decode((await call('GET', '/orders/$id/invoice/xml', token: t)).bytes!);
      expect(x, isNot(contains('<script>')));
      expect(x, contains('&lt;script&gt;'));
      expect(x, contains('&amp; Cia'));
    });

    test('regra 7: pedido de outra conta → 404 nas quatro rotas', () async {
      final id = await approved();
      final other = await target.otherUserToken!();
      for (final p in ['receipt', 'invoice', 'invoice/pdf', 'invoice/xml']) {
        final r = await call('GET', '/orders/$id/$p', token: other);
        expect((r.statusCode, code(r)), (404, 'order_not_found'), reason: p);
      }
    });
  });

  group('avaliações 1.4.0 (019)', () {
    late String token;
    setUp(() async {
      // Conta nova: nunca recebeu nada (as avaliações de outras rodadas não atrapalham).
      final reg = await call('POST', '/auth/register', body: newAccount());
      expect(reg.statusCode, anyOf(200, 201));
      token = reg.body!['token'] as String;
    });

    Future<String> received({String product = 'p_caffe_mocha'}) async {
      final id = (await placeOrder(token, deliverOrder(product: product))).body!['id'] as String;
      for (var i = 0; i < 4; i++) {
        await call('POST', '/demo/orders/$id/advance', token: await admin());
      }
      final r = await call('POST', '/orders/$id/received', token: token);
      expect(r.statusCode, 200, reason: '${r.body}');
      return id;
    }

    Future<ContractResponse> rateProduct(String product, Object? rating, [Object? comment]) =>
        call('PUT', '/me/reviews/products/$product', token: token, body: {'rating': rating, 'comment': comment});

    test('regra 1: café nunca recebido → canReview false e 403 review_not_allowed', () async {
      final p = await call('GET', '/products/p_flat_white', token: token);
      expect((p.body!['canReview'], p.body!['myReview']), (false, null));
      final r = await rateProduct('p_flat_white', 5);
      expect((r.statusCode, code(r)), (403, 'review_not_allowed'));
    });

    test('regras 2 e 3: recebido → cria, editar não duplica; selo e média mudam', () async {
      await received();
      final before = await call('GET', '/products/p_caffe_mocha/reviews', token: token);
      expect((await call('GET', '/products/p_caffe_mocha', token: token)).body!['canReview'], isTrue);
      final created = await rateProduct('p_caffe_mocha', 1, 'Fraco hoje');
      expect((created.statusCode, created.body!['rating'], created.body!['status']), (200, 1, 'visible'));
      final page = await call('GET', '/products/p_caffe_mocha/reviews', token: token);
      expect(page.body!['total'], (before.body!['total'] as int) + 1);
      expect(page.body!['average'], lessThan(before.body!['average'] as num));
      final mine = (page.body!['items'] as List).cast<Map>().firstWhere((i) => i['comment'] == 'Fraco hoje');
      expect(mine['verifiedPurchase'], isTrue);
      final edited = await rateProduct('p_caffe_mocha', 4, 'Melhorou');
      expect(edited.body!['rating'], 4);
      final again = await call('GET', '/products/p_caffe_mocha/reviews', token: token);
      expect(again.body!['total'], page.body!['total']);
      final detail = await call('GET', '/products/p_caffe_mocha', token: token);
      expect(((detail.body!['myReview'] as Map)['comment']), 'Melhorou');
    });

    test('regras 4 e 5: pedido em rota → 409; recebido cria; não aparece nos produtos', () async {
      final open = (await placeOrder(token, deliverOrder())).body!['id'] as String;
      final early = await call('PUT', '/orders/$open/rating', token: token, body: {'rating': 5});
      expect((early.statusCode, code(early)), (409, 'order_not_received'));
      expect((await call('GET', '/orders/$open', token: token)).body!['rating'], isNull);
      final id = await received();
      final pending = (await call('GET', '/orders/$id', token: token)).body!['rating'] as Map;
      expect((pending['orderRated'], (pending['pendingProductIds'] as List).join(',')), (false, 'p_caffe_mocha'));
      final r = await call('PUT', '/orders/$id/rating', token: token, body: {'rating': 5, 'comment': 'Pedido da experiência'});
      expect(r.statusCode, 200);
      final state = (await call('GET', '/orders/$id', token: token)).body!['rating'] as Map;
      expect(state['orderRated'], isTrue);
      final page = await call('GET', '/products/p_caffe_mocha/reviews', token: token, query: {'limit': '20'});
      expect((page.body!['items'] as List).any((i) => (i as Map)['comment'] == 'Pedido da experiência'), isFalse);
    });

    test('regras 6, 7 e 8: limite, só espaços, texto malicioso e invisíveis', () async {
      await received();
      final long = await rateProduct('p_caffe_mocha', 3, 'a' * 251);
      expect((long.statusCode, code(long)), (400, 'validation_error'));
      expect((await rateProduct('p_caffe_mocha', 3, '☕' * 250)).statusCode, 200);
      expect((await rateProduct('p_caffe_mocha', 3, '   ')).body!['comment'], isNull);
      const xss = '<script>alert(1)</script>';
      expect((await rateProduct('p_caffe_mocha', 3, xss)).body!['comment'], xss);
      const sql = "' OR '1'='1";
      expect((await rateProduct('p_caffe_mocha', 3, sql)).body!['comment'], sql);
      expect((await rateProduct('p_caffe_mocha', 3, 'bom\u{200B}\u{202E}café')).body!['comment'], 'bomcafé');
      final bad = await rateProduct('p_caffe_mocha', 6);
      expect((bad.statusCode, code(bad)), (400, 'validation_error'));
    });

    test('regra 9: pedido de outra conta → 404 order_not_found', () async {
      final id = await received();
      final other = await target.otherUserToken!();
      final r = await call('PUT', '/orders/$id/rating', token: other, body: {'rating': 5});
      expect((r.statusCode, code(r)), (404, 'order_not_found'));
    });
  });

  group('notificações 1.4.0 (020)', () {
    late String token;
    setUp(() async {
      final reg = await call('POST', '/auth/register', body: newAccount());
      expect(reg.statusCode, anyOf(200, 201));
      token = reg.body!['token'] as String;
    });

    Future<List<Map>> all() async {
      final items = <Map>[];
      String? cursor;
      do {
        final r = await call('GET', '/me/notifications', token: token, query: {if (cursor != null) 'cursor': cursor});
        expect(r.statusCode, 200, reason: '${r.body}');
        items.addAll((r.body!['items'] as List).cast<Map>());
        cursor = r.body!['nextCursor'] as String?;
      } while (cursor != null);
      return items;
    }

    /// Tipos do pedido na ordem em que foram criados.
    Future<List<String>> typesOf(String orderId) async =>
        [for (final n in (await all()).reversed) if ((n['link'] as Map)['orderId'] == orderId) n['type'] as String];

    Future<int> unread() async => (await call('GET', '/me/notifications/unread-count', token: token)).body!['count'] as int;

    Future<String> placed({bool pickUp = false, int advance = 0}) async {
      final body = deliverOrder();
      if (pickUp) {
        body['deliveryType'] = 'pick_up';
        body.remove('address');
      }
      final id = (await placeOrder(token, body)).body!['id'] as String;
      for (var i = 0; i < advance; i++) {
        await call('POST', '/demo/orders/$id/advance', token: await admin());
      }
      return id;
    }

    test('regra 1: pedido aprovado → order_confirmed para o detalhamento; contador sobe', () async {
      expect(await unread(), 0);
      final id = await placed();
      final list = await all();
      final n = list.firstWhere((n) => n['type'] == 'order_confirmed');
      expect(((n['link'] as Map)['screen'], (n['link'] as Map)['orderId'], n['read']), ('order_detail', id, false));
      expect(n['title'], 'Pedido confirmado');
      expect(await unread(), list.where((n) => n['read'] == false).length);
    });

    test('regras 2 e 3: saiu, porta, recebido → delivered e rate_order, na ordem', () async {
      final id = await placed(advance: 4);
      final r = await call('POST', '/orders/$id/received', token: token);
      expect(r.statusCode, 200);
      final types = (await typesOf(id)).where((t) => t != 'invoice_issued').toList();
      expect(types.join(','), 'order_confirmed,out_for_delivery,at_door,delivered,rate_order');
      final rate = (await all()).firstWhere((n) => n['type'] == 'rate_order');
      expect((rate['link'] as Map)['screen'], 'order_rating');
    });

    test('regras 4 e 5: ausente depois de recebido → nada; ausente sem recebido → courier_absent_retry', () async {
      final a = await placed(advance: 4);
      await call('POST', '/orders/$a/received', token: token);
      final before = (await typesOf(a)).length;
      expect((await call('POST', '/demo/orders/$a/courier', token: await admin(), body: {'mark': 'absent'})).statusCode, 200);
      expect((await typesOf(a)).length, before);
      final b = await placed(advance: 4);
      expect((await call('POST', '/demo/orders/$b/courier', token: await admin(), body: {'mark': 'absent'})).statusCode, 200);
      expect(await typesOf(b), contains('courier_absent_retry'));
    });

    test('regra 6: cancelar → order_cancelled; settle → refund_available; refund → refund_completed', () async {
      final id = await placed(advance: 1);
      expect((await call('POST', '/orders/$id/cancel', token: token)).statusCode, 200);
      await call('POST', '/demo/orders/$id/cancellation/settle', token: await admin());
      final r = await call('POST', '/orders/$id/refund', token: token, headers: {'Idempotency-Key': key()});
      expect(r.statusCode, 200);
      final types = await typesOf(id);
      for (final t in ['order_cancelled', 'refund_available', 'refund_completed']) {
        expect(types, contains(t));
      }
      expect(types.indexOf('order_cancelled'), lessThan(types.indexOf('refund_completed')));
      final done = (await all()).firstWhere((n) => n['type'] == 'refund_completed');
      expect(done['title'] as String, startsWith('Reembolso concluído: R\$ '));
    });

    test('regra 7: nota emitida → invoice_issued; estorno → payment_refunded', () async {
      final id = await placed();
      expect((await call('GET', '/orders/$id/invoice', token: token)).body!['status'], 'issued');
      expect(await typesOf(id), contains('invoice_issued'));
      token = await login(); // a conta de demonstração tem cartão salvo
      await clearCart(token);
      await addToCart(token, 'p_caffe_panna');
      final refunded = await placeOrder(token, cartOrder(cardId: await firstCardId(token)));
      expect((refunded.body!['payment'] as Map)['status'], 'refunded');
      final n = (await all())
          .firstWhere((n) => n['type'] == 'payment_refunded' && (n['link'] as Map)['orderId'] == refunded.body!['id']);
      expect(n['title'] as String, startsWith('O valor de R\$ '));
    });

    test('regra 8: Pix pendente → pix_expiring para a tela do Pix (uma vez); Pix pago → nenhum', () async {
      await addToCart(token, 'p_caffe_mocha');
      final id = (await placeOrder(token, cartOrder(payment: 'pix'))).body!['id'] as String;
      final first = await call('POST', '/demo/pix/$id/expiring', token: await admin());
      expect((first.statusCode, first.body!['notified']), (200, true));
      expect((await call('POST', '/demo/pix/$id/expiring', token: await admin())).body!['notified'], isFalse);
      final n = (await all()).firstWhere((n) => n['type'] == 'pix_expiring');
      expect(((n['link'] as Map)['screen'], n['title']), ('pix', 'Seu Pix expira em 2 minutos'));
      await call('POST', '/demo/orders/$id/pix/settle', token: await admin());
      expect((await call('POST', '/demo/pix/$id/expiring', token: await admin())).body!['notified'], isFalse);
      expect((await typesOf(id)).where((t) => t == 'pix_expiring').length, 1);
    });

    test('regra 9: read e read-all', () async {
      await placed();
      final n = (await all()).first;
      final r1 = await call('POST', '/me/notifications/${n['id']}/read', token: token);
      final r2 = await call('POST', '/me/notifications/${n['id']}/read', token: token);
      expect((r1.statusCode, r2.statusCode), (204, 204));
      expect((await all()).firstWhere((x) => x['id'] == n['id'])['read'], isTrue);
      expect((await call('POST', '/me/notifications/read-all', token: token)).statusCode, 204);
      expect(await unread(), 0);
    });

    test('regra 10: notificação de outra conta → 404 e nunca na lista', () async {
      await placed();
      final mine = (await all()).first['id'];
      final other = await target.otherUserToken!();
      final r = await call('POST', '/me/notifications/$mine/read', token: other);
      expect((r.statusCode, code(r)), (404, 'notification_not_found'));
      final theirs = await call('GET', '/me/notifications', token: other);
      expect((theirs.body!['items'] as List).any((n) => (n as Map)['id'] == mine), isFalse);
      final none = await call('POST', '/me/notifications/ntf_nao_existe/read', token: token);
      expect(code(none), 'notification_not_found');
    });

    test('regra 11: paginação de 20 sem repetir; limit fora da faixa → 400', () async {
      for (var i = 0; i < 6; i++) {
        await placed(pickUp: true, advance: 3); // confirmado, pronto, entregue e convite
      }
      final first = await call('GET', '/me/notifications', token: token);
      expect((first.body!['items'] as List).length, 20);
      expect(first.body!['nextCursor'], isNotNull);
      final items = await all();
      expect(items.length, greaterThanOrEqualTo(24));
      expect(items.map((n) => n['id']).toSet().length, items.length);
      expect(await unread(), items.length);
      final bad = await call('GET', '/me/notifications', token: token, query: {'limit': '21'});
      expect((bad.statusCode, code(bad)), (400, 'validation_error'));
    });
  });

  group('perfil 1.5.0 (010)', () {
    late Map<String, dynamic> account;
    late String token;
    setUp(() async {
      account = newAccount();
      final reg = await call('POST', '/auth/register', body: account);
      expect(reg.statusCode, anyOf(200, 201));
      token = reg.body!['token'] as String;
    });

    Future<Map> me([String? t]) async => (await call('GET', '/me', token: t ?? token)).body!;

    test('regra 1: PATCH /me muda nome e usuário; o login aceita o usuário novo', () async {
      expect((await me())['hasPassword'], true);
      final novo = 'nova${random.nextInt(1 << 20)}';
      final r = await call('PATCH', '/me', token: token, body: {'name': 'Joana Nova', 'username': novo.toUpperCase()});
      expect(r.statusCode, 200, reason: '${r.body}');
      expect((r.body!['name'], r.body!['username']), ('Joana Nova', novo));
      expect(((await me())['username']), novo);
      final l = await call('POST', '/auth/login', body: {'identifier': novo, 'password': account['password']});
      expect(l.statusCode, 200);
    });

    test('regras 2 e 3: usuário de outra conta → 409; vazio, extra ou formato → 400', () async {
      final taken = await call('PATCH', '/me', token: token, body: {'username': demoUsername.toUpperCase()});
      expect((taken.statusCode, code(taken)), (409, 'username_taken'));
      expect((await me())['username'], account['username']);
      for (final body in <Map<String, dynamic>>[
        {},
        {'name': 'Ok', 'email': 'x@y.z'},
        {'username': '9abc'},
        {'name': '   '},
      ]) {
        final r = await call('PATCH', '/me', token: token, body: body);
        expect((r.statusCode, code(r)), (400, 'validation_error'), reason: '$body');
      }
    });

    test('regras 4 e 5: troca de e-mail com a senha; e-mail em uso → 409; senha errada → 400', () async {
      final email = 'troca${random.nextInt(1 << 20)}${seq++}@coffee.dev';
      final wrong = await call('PUT', '/me/email', token: token, body: {'email': email, 'password': 'errada123'});
      expect((wrong.statusCode, code(wrong)), (400, 'validation_error'));
      final taken = await call('PUT', '/me/email', token: token, body: {'email': demoEmail, 'password': account['password']});
      expect((taken.statusCode, code(taken)), (409, 'email_taken'));
      final ok = await call('PUT', '/me/email', token: token, body: {'email': email.toUpperCase(), 'password': account['password']});
      expect(ok.statusCode, 200, reason: '${ok.body}');
      expect((ok.body!['email'], ok.body!['emailConfirmed']), (email, true));
      final novo = await call('POST', '/auth/login', body: {'email': email, 'password': account['password']});
      expect(novo.statusCode, 200);
      final velho = await call('POST', '/auth/login', body: {'email': account['email'], 'password': account['password']});
      expect(velho.statusCode, 401);
    });

    test('regras 6 e 7: senha atual errada → 400; certa → 204 e só a sessão atual continua', () async {
      final other = await login(account['email'] as String, account['password'] as String);
      final wrong = await call('PUT', '/me/password', token: token, body: {'currentPassword': 'errada123', 'newPassword': 'novaSenha9'});
      expect((wrong.statusCode, code(wrong)), (400, 'validation_error'));
      final weak = await call('PUT', '/me/password', token: token, body: {'currentPassword': account['password'], 'newPassword': 'semnumero'});
      expect((weak.statusCode, code(weak)), (400, 'validation_error'));
      final ok = await call('PUT', '/me/password', token: token, body: {'currentPassword': account['password'], 'newPassword': 'novaSenha9'});
      expect(ok.statusCode, 204, reason: '${ok.body}');
      expect((await call('GET', '/me', token: token)).statusCode, 200);
      expect((await call('GET', '/me', token: other)).statusCode, 401);
      final l = await call('POST', '/auth/login', body: {'email': account['email'], 'password': 'novaSenha9'});
      expect(l.statusCode, 200);
    });

    test('regra 8: conta Google sem senha cria a senha sem a atual', () async {
      final g = await call('POST', '/auth/external', body: {'provider': 'google', 'grant': 'demo-google'});
      final gt = g.body!['token'] as String;
      if ((await me(gt))['hasPassword'] == false) {
        final r = await call('PUT', '/me/password', token: gt, body: {'newPassword': 'cafeGoogle1'});
        expect(r.statusCode, 204, reason: '${r.body}');
        expect((await me(gt))['hasPassword'], true);
      } else {
        // Já criou a senha numa rodada anterior: agora a atual é exigida.
        final r = await call('PUT', '/me/password', token: gt, body: {'newPassword': 'cafeGoogle1'});
        expect((r.statusCode, code(r)), (400, 'validation_error'));
      }
    });

    test('regras 9 e 10: histórico do dono, mais novo primeiro, cursor sem repetir nem pular', () async {
      final empty = await call('GET', '/me/orders', token: token);
      expect(empty.statusCode, 200);
      expect(empty.body!['items'], isEmpty);
      expect(empty.body!['nextCursor'], isNull);
      final ids = <String>[];
      for (var i = 0; i < 3; i++) {
        ids.add((await placeOrder(token, deliverOrder(quantity: i + 1))).body!['id'] as String);
      }
      final seen = <Map>[];
      String? cursor;
      do {
        final r = await call('GET', '/me/orders', token: token, query: {'limit': '2', if (cursor != null) 'cursor': cursor});
        expect(r.statusCode, 200, reason: '${r.body}');
        seen.addAll((r.body!['items'] as List).cast<Map>());
        cursor = r.body!['nextCursor'] as String?;
      } while (cursor != null);
      expect(seen.map((o) => o['id']).toList(), ids.reversed.toList());
      final first = seen.last;
      final detail = (await call('GET', '/orders/${first['id']}', token: token)).body!;
      expect(first['total'], (detail['summary'] as Map)['total']);
      expect(first['itemsSummary'], 'Caffe Mocha M ×1');
      expect(seen.first['itemsSummary'], 'Caffe Mocha M ×3');
      expect(first['number'], (first['id'] as String).replaceFirst('ord_', ''));
      final demo = await call('GET', '/me/orders', token: await login());
      expect((demo.body!['items'] as List).any((o) => ids.contains((o as Map)['id'])), false);
      final bad = await call('GET', '/me/orders', token: token, query: {'limit': '50'});
      expect((bad.statusCode, code(bad)), (400, 'validation_error'));
    });
  });

  group('meus cartões 1.5.0 (011-B)', () {
    test('regras 1 a 3: remover tira da lista e do pagamento; de novo ou de outra conta → 404', () async {
      final reg = await call('POST', '/auth/register', body: newAccount());
      final token = reg.body!['token'] as String;
      final exp = '12/${(DateTime.now().year + 4) % 100}';
      final created = await call('POST', '/me/cards',
          token: token, body: {'number': '4242 4242 4242 4242', 'holderName': 'Joana Prado', 'expiry': exp, 'cvv': '123'});
      expect(created.statusCode, 201, reason: '${created.body}');
      final id = created.body!['id'] as String;
      await call('POST', '/me/cart/items', token: token, body: {'productId': 'p_caffe_mocha', 'size': 'M', 'quantity': 1});
      final paid = await placeOrder(token, cartOrder(cardId: id), key());
      expect(paid.statusCode, anyOf(200, 201), reason: '${paid.body}');
      final orderId = paid.body!['id'] as String;

      final other = await login();
      final foreign = await call('DELETE', '/me/cards/$id', token: other);
      expect((foreign.statusCode, code(foreign)), (404, 'card_not_found'));

      final removed = await call('DELETE', '/me/cards/$id', token: token);
      expect(removed.statusCode, 204);
      final list = (await call('GET', '/me/cards', token: token)).body!['items'] as List;
      expect(list.any((c) => (c as Map)['id'] == id), false);
      final again = await call('DELETE', '/me/cards/$id', token: token);
      expect((again.statusCode, code(again)), (404, 'card_not_found'));

      await call('POST', '/me/cart/items', token: token, body: {'productId': 'p_caffe_mocha', 'size': 'M', 'quantity': 1});
      final refused = await placeOrder(token, cartOrder(cardId: id), key());
      expect((refused.statusCode, code(refused)), (404, 'card_not_found'));
      final old = await call('GET', '/orders/$orderId', token: token);
      expect((old.body!['payment'] as Map)['cardLast4'], '4242');
    });
  });

  group('endereço pelo perfil 1.5.0 (014-C)', () {
    test('trocar o endereço não muda o endereço dos pedidos já feitos', () async {
      final token = (await call('POST', '/auth/register', body: newAccount())).body!['token'] as String;
      final first = await call('PUT', '/me/address', token: token, body: {
        'cep': '77001-002', 'street': 'Praça Girassóis', 'district': 'Plano Diretor Norte', 'block': 'Quadra 104 Norte', 'lot': '10'
      });
      expect(first.statusCode, 200, reason: '${first.body}');
      final order = await placeOrder(token, deliverOrder());
      final id = order.body!['id'] as String;
      final before = (await call('GET', '/orders/$id', token: token)).body!['address'];
      final changed = await call('PUT', '/me/address', token: token, body: {
        'cep': '77001-002', 'street': 'Praça Girassóis', 'district': 'Plano Diretor Norte', 'block': 'Quadra 104 Norte', 'lot': '22'
      });
      expect(changed.statusCode, 200, reason: '${changed.body}');
      expect(changed.body!['lot'], '22');
      final after = (await call('GET', '/orders/$id', token: token)).body!['address'];
      expect(after, before);
    });
  });

  group('meus dados e excluir conta 1.5.0 (021-B)', () {
    Future<(String, Map<String, dynamic>)> fresh() async {
      final body = newAccount();
      final reg = await call('POST', '/auth/register', body: body);
      expect(reg.statusCode, 201, reason: '${reg.body}');
      return (reg.body!['token'] as String, body);
    }

    test('regras 1 a 4: exportar com a senha; sem segredos; senha errada 400; de novo 429', () async {
      final (token, acc) = await fresh();
      await call('PATCH', '/me', token: token, body: {'name': '=SOMA(A1)'});
      final wrong = await call('POST', '/me/data-export', token: token, body: {'password': 'errada123'});
      expect(wrong.statusCode, 400);
      final ok = await call('POST', '/me/data-export', token: token, body: {'password': acc['password']});
      expect(ok.statusCode, 200, reason: '${ok.body}');
      for (final k in ['perfil', 'cartoes', 'pedidos', 'pagamentos', 'avaliacoes', 'favoritos', 'notificacoes', 'cupons', 'aceites']) {
        expect(ok.body!.containsKey(k), isTrue, reason: k);
      }
      final text = ok.body.toString();
      for (final secret in [acc['password'] as String, token, 'password_hash', 'cvv']) {
        expect(text.contains(secret), isFalse, reason: secret);
      }
      final name = (ok.body!['perfil'] as Map)['nome'] as String;
      if (name.contains('SOMA')) expect(name, "'=SOMA(A1)");
      final again = await call('POST', '/me/data-export', token: token, body: {'password': acc['password']});
      expect((again.statusCode, code(again)), (429, 'export_too_soon'));
    });

    test('regras 5 e 7: pedido em andamento impede; excluir encerra a sessão e libera e-mail e usuário', () async {
      final (token, acc) = await fresh();
      await call('PUT', '/me/address', token: token, body: {
        'cep': '77001-002', 'street': 'Praça Girassóis', 'district': 'Plano Diretor Norte', 'block': 'Quadra 104 Norte', 'lot': '10'
      });
      final order = await placeOrder(token, deliverOrder());
      expect(order.statusCode, anyOf(200, 201), reason: '${order.body}');
      final preview = await call('GET', '/me/deletion', token: token);
      expect(preview.statusCode, 200);
      expect((preview.body!['orderInProgress'], preview.body!['confirmWith']), (true, 'password'));
      final blocked = await call('POST', '/me/delete', token: token, body: {'password': acc['password']});
      expect((blocked.statusCode, code(blocked)), (409, 'order_in_progress'));
      final cancel = await call('POST', '/orders/${order.body!['id']}/cancel', token: token);
      expect(cancel.statusCode, 200, reason: '${cancel.body}');
      final withRefund = (await call('GET', '/me/deletion', token: token)).body!;
      expect(withRefund['orderInProgress'], false);
      if (withRefund['refundAvailable'] != null) {
        final refused = await call('POST', '/me/delete', token: token, body: {'password': acc['password']});
        expect((refused.statusCode, code(refused)), (409, 'refund_not_accepted'));
      }
      final wrong = await call('POST', '/me/delete', token: token, body: {'password': 'errada123'});
      expect(wrong.statusCode, 400);
      final done = await call('POST', '/me/delete', token: token, body: {'password': acc['password'], 'acceptRefundLoss': true});
      expect(done.statusCode, 204, reason: '${done.body}');
      expect((await call('GET', '/me', token: token)).statusCode, 401);
      final login = await call('POST', '/auth/login', body: {'identifier': acc['email'], 'password': acc['password']});
      expect(login.statusCode, 401);
      final again = await call('POST', '/auth/register', body: acc);
      expect(again.statusCode, 201, reason: '${again.body}');
    });
  });

  group('meus cupons 1.5.0 (022-B)', () {
    test('regras 1, 2 e 5: conta nova tem BEMVINDO10 sem "vence hoje"; usado vai para o histórico', () async {
      final token = (await call('POST', '/auth/register', body: newAccount())).body!['token'] as String;
      final wallet = await call('GET', '/me/coupons', token: token);
      expect(wallet.statusCode, 200);
      expect(wallet.body!['history'], isEmpty);
      final welcome = (wallet.body!['items'] as List).cast<Map>().singleWhere((c) => c['code'] == 'BEMVINDO10');
      expect(welcome['expiresToday'], false);
      final exp = '12/${(DateTime.now().year + 4) % 100}';
      final card = await call('POST', '/me/cards',
          token: token, body: {'number': '4242 4242 4242 4242', 'holderName': 'Joana Prado', 'expiry': exp, 'cvv': '123'});
      await call('POST', '/me/cart/items', token: token, body: {'productId': 'p_caffe_mocha', 'size': 'M', 'quantity': 2});
      final applied = await call('PUT', '/me/cart/coupon', token: token, body: {'code': 'BEMVINDO10'});
      expect(applied.statusCode, 200, reason: '${applied.body}');
      final paid = await placeOrder(token, cartOrder(cardId: card.body!['id'] as String), key());
      expect(paid.statusCode, anyOf(200, 201), reason: '${paid.body}');
      final after = await call('GET', '/me/coupons', token: token);
      expect((after.body!['items'] as List).any((c) => (c as Map)['code'] == 'BEMVINDO10'), false);
      final used = (after.body!['history'] as List).cast<Map>().singleWhere((c) => c['code'] == 'BEMVINDO10');
      expect((used['status'], used['orderId']), ('used', paid.body!['id']));
    });
  });

  // -- onda 7 (1.6.0) --

  group('adm base 1.6.0 (024)', () {
    const adminRoutes = ['/admin/dashboard', '/admin/orders', '/admin/orders/ord_1001', '/admin/audit', '/admin/demo'];

    /// Todas as páginas de uma lista do ADM.
    Future<List<Map>> allPages(String token, String path, Map<String, String> query) async {
      final items = <Map>[];
      String? cursor;
      do {
        final r = await call('GET', path, token: token, query: {...query, if (cursor != null) 'cursor': cursor});
        expect(r.statusCode, 200, reason: '${r.body}');
        items.addAll((r.body!['items'] as List).cast<Map>());
        cursor = r.body!['nextCursor'] as String?;
      } while (cursor != null);
      return items;
    }

    test('regra 1: sem token → 401; cliente → 403 forbidden, e a tentativa fica registrada', () async {
      final client = await login();
      final before = await target.deniedCount?.call();
      for (final path in adminRoutes) {
        final none = await call('GET', path);
        expect((none.statusCode, code(none)), (401, 'unauthorized'), reason: path);
        final r = await call('GET', path, token: client);
        expect((r.statusCode, code(r)), (403, 'forbidden'), reason: path);
        expect((r.body!['error'] as Map)['message'], 'Acesso negado.');
      }
      if (before != null) expect(await target.deniedCount!(), before + adminRoutes.length);
    });

    test('regra 2: admin → 200 em todas as rotas; índices batem com as listas', () async {
      final token = await admin();
      for (final path in adminRoutes) {
        final r = await call('GET', path, token: token);
        expect(r.statusCode, 200, reason: '$path ${r.body}');
      }
      final d = (await call('GET', '/admin/dashboard', token: token)).body!;
      final today = await allPages(token, '/admin/orders', {'filter': 'today'});
      final approved = today.where((o) => !const {'awaiting_payment', 'not_paid'}.contains(o['status']));
      expect(d['ordersToday'], approved.length);
      expect(d['ordersToday'], greaterThanOrEqualTo(3), reason: 'seed com pedidos do dia');
      final open = await allPages(token, '/admin/orders', {'filter': 'open'});
      expect(d['openOrders'], open.length);
      expect((d['salesToday'] as num) > 0, isTrue);
      expect(d['pendingReviews'], greaterThanOrEqualTo(0));
    });

    test('detalhe: cliente pelo nome e @usuário, só os 4 últimos do cartão; inexistente → 404', () async {
      final token = await admin();
      final r = await call('GET', '/admin/orders/ord_1001', token: token);
      expect(r.statusCode, 200);
      expect((r.body!['customer'] as Map)['username'], demoUsername);
      final text = jsonEncode(r.body);
      for (final secret in const ['"number":"4', 'cvv', 'passwordHash', 'token']) {
        expect(text.contains(secret), isFalse, reason: secret);
      }
      final missing = await call('GET', '/admin/orders/ord_inexistente', token: token);
      expect((missing.statusCode, code(missing)), (404, 'order_not_found'));
    });

    test('regra 3: conta Google que virou ADM → 403 staff_password_only no Google, com o código enviado', () async {
      await target.setRole!('bia.google@coffee.dev', 'adm');
      final r = await call('POST', '/auth/external', body: {'provider': 'google', 'grant': 'demo-google'});
      expect((r.statusCode, code(r)), (403, 'staff_password_only'));
      final details = (r.body!['error'] as Map)['details'] as Map;
      expect((details['role'], details['codeSent']), ('adm', true));
    }, skip: target.setRole == null ? 'sem troca de papel no alvo' : false);

    test('regra 4: login de ADM com "lembrar" → sem lembrete', () async {
      final r = await call('POST', '/auth/login', body: {'identifier': adminUsername, 'password': demoPassword, 'remember': 'body'});
      expect(r.statusCode, 200);
      expect(r.body!.containsKey('rememberToken'), isFalse);
      expect(r.headers['set-cookie'], isNull);
      expect((r.body!['user'] as Map)['role'], 'adm');
    });

    test('regra 5: conta rebaixada com a sessão aberta → a próxima chamada de ADM dá 403', () async {
      await target.setRole!(demoEmail, 'adm');
      final token = await login();
      expect((await call('GET', '/admin/dashboard', token: token)).statusCode, 200);
      await target.setRole!(demoEmail, 'cliente');
      final r = await call('GET', '/admin/dashboard', token: token);
      expect((r.statusCode, code(r)), (403, 'forbidden'));
    }, skip: target.setRole == null ? 'sem troca de papel no alvo' : false);

    test('regra 6: filtro desconhecido, cursor adulterado ou tipo fora da lista → 400', () async {
      final token = await admin();
      for (final (path, query) in [
        ('/admin/orders', {'filter': "' OR '1'='1"}),
        ('/admin/orders', {'status': '<script>'}),
        ('/admin/orders', {'cursor': 'nao-e-cursor!'}),
        ('/admin/audit', {'type': 'drop'}),
        ('/admin/audit', {'from': 'ontem'}),
        ('/admin/audit', {'cursor': 'x' * 200}),
      ]) {
        final r = await call('GET', path, token: token, query: query);
        expect((r.statusCode, code(r)), (400, 'validation_error'), reason: '$path $query');
      }
    });

    test('regras 7 e 9: avanço pelo ADM → 200 e entra no registro, mais novo primeiro, 20 por vez', () async {
      final ana = await login();
      final id = (await placeOrder(ana, deliverOrder())).body!['id'] as String;
      final token = await admin();
      for (var i = 0; i < 21; i++) {
        final r = await call('POST', '/demo/orders/$id/advance', token: token);
        expect(r.statusCode, 200);
      }
      expect((await call('GET', '/orders/$id', token: ana)).body!['status'], 'at_door');
      final page = await call('GET', '/admin/audit', token: token, query: {'type': 'demo'});
      final items = (page.body!['items'] as List).cast<Map>();
      expect(items, hasLength(20));
      expect(page.body!['nextCursor'], isNotNull);
      expect((items.first['action'], items.first['targetId'], items.first['adminUsername']), ('demo.advance', id, adminUsername));
      final times = items.map((e) => DateTime.parse(e['createdAt'] as String)).toList();
      for (var i = 1; i < times.length; i++) {
        expect(!times[i].isAfter(times[i - 1]), isTrue, reason: 'mais novo primeiro');
      }
      final next = await call('GET', '/admin/audit',
          token: token, query: {'type': 'demo', 'cursor': page.body!['nextCursor'] as String});
      expect((next.body!['items'] as List), isNotEmpty);
      final text = jsonEncode(items);
      for (final secret in const ['password', 'token', 'cvv']) {
        expect(text.contains('"$secret"'), isFalse, reason: secret);
      }
    });

    test('regra 9: cliente chamando /demo/* → 403 forbidden; sem sessão → 401', () async {
      final ana = await login();
      final id = (await placeOrder(ana, deliverOrder())).body!['id'] as String;
      for (final path in ['/demo/orders/$id/advance', '/demo/deliveries/sweep', '/demo/orders/$id/pix/settle']) {
        final r = await call('POST', path, token: ana);
        expect((r.statusCode, code(r)), (403, 'forbidden'), reason: path);
        final none = await call('POST', path);
        expect((none.statusCode, code(none)), (401, 'unauthorized'), reason: path);
      }
      expect((await call('GET', '/orders/$id', token: ana)).body!['status'], 'placed');
    });

    test('regra 10: GET /demo/inbox continua sem sessão; /admin/demo lista as operações', () async {
      final inbox = await call('GET', '/demo/inbox', query: {'to': demoUsername});
      expect(inbox.statusCode, 200);
      final demo = await call('GET', '/admin/demo', token: await admin());
      expect(demo.body!['enabled'], isTrue);
      expect((demo.body!['operations'] as List), contains('order.advance'));
    });

    test('modo de demonstração desligado → /admin/demo com enabled false', () async {
      final off = target.makeDemoOffClient!();
      final token = await admin();
      final r = await call('GET', '/admin/demo', token: token, client: off);
      expect(r.statusCode, 200);
      expect(r.body!['enabled'], isFalse);
      expect(r.body!['operations'] as List, isEmpty);
    }, skip: target.makeDemoOffClient == null ? 'sem alvo com o modo desligado' : false);

    test('inter tela forçada: o ADM envia, o cliente vê uma vez, o ADM nunca vê', () async {
      final adm = await admin();
      final client = await login();
      await call('GET', '/me/notifications/unread-count', token: client); // limpa envios antigos
      final denied = await call('POST', '/demo/inter-screens', token: client, body: {'screen': 'server_down'});
      expect((denied.statusCode, code(denied)), (403, 'forbidden'));
      final bad = await call('POST', '/demo/inter-screens', token: adm, body: {'screen': 'session_expired'});
      expect((bad.statusCode, code(bad)), (400, 'validation_error'));
      final sent = await call('POST', '/demo/inter-screens', token: adm, body: {'screen': 'server_down'});
      expect(sent.statusCode, 201, reason: '${sent.body}');
      expect(sent.body!['screen'], 'server_down');
      final first = (await call('GET', '/me/notifications/unread-count', token: client)).body!;
      expect((first['demoInterScreen'] as Map)['screen'], 'server_down');
      final again = (await call('GET', '/me/notifications/unread-count', token: client)).body!;
      expect(again.containsKey('demoInterScreen'), isFalse, reason: 'cada conta vê cada envio uma vez');
      final own = (await call('GET', '/me/notifications/unread-count', token: adm)).body!;
      expect(own.containsKey('demoInterScreen'), isFalse, reason: 'nunca para o ADM');
    });
  });

  group('adm operação 1.6.0 (025)', () {
    Map<String, dynamic> productBody({String name = 'Café de teste', String status = 'active'}) => {
          'categoryId': 'latte',
          'name': name,
          'subtitle': 'Feito pela bateria',
          'description': 'Produto criado pelo teste do contrato.',
          'status': status,
          'sizes': [
            {'code': 'S', 'price': 8.0, 'cost': 3.0},
            {'code': 'M', 'price': 10.0, 'cost': 12.0},
          ],
        };

    Future<String> newProduct(String adm) async {
      final r = await call('POST', '/admin/products', token: adm, body: productBody());
      expect(r.statusCode, 201, reason: '${r.body}');
      return r.body!['id'] as String;
    }

    String suffix() => DateTime.now().microsecondsSinceEpoch.toRadixString(36).toUpperCase();

    test('FR-002: grão, índices de sabor e leite gravados e vistos pelo cliente; índice fora da faixa → 400', () async {
      final adm = await admin();
      final client = await login();
      final beans = (await call('GET', '/admin/beans', token: adm)).body!['items'] as List;
      expect(beans, isNotEmpty);
      final beanId = (beans.first as Map)['id'] as String;
      const profile = {'bitterness': 3.5, 'sweetness': 2.0, 'acidity': 1.0, 'body': 4.5};
      final bad = await call('POST', '/admin/products',
          token: adm, body: {...productBody(), 'profile': {...profile, 'body': 5.3}});
      expect(bad.statusCode, 400);
      final r = await call('POST', '/admin/products',
          token: adm, body: {...productBody(), 'beanId': beanId, 'profile': profile, 'hasMilk': true});
      expect(r.statusCode, 201, reason: '${r.body}');
      expect((r.body!['beanId'], r.body!['hasMilk'], (r.body!['profile'] as Map)['body']), (beanId, true, 4.5));
      final seen = (await call('GET', '/products/${r.body!['id']}', token: client)).body!;
      expect(((seen['bean'] as Map)['id'], (seen['profile'] as Map)['bitterness']), (beanId, 3.5));
    });

    test('regras 1 e 2: produto novo no catálogo; indisponível não entra no carrinho; arquivado some; vendido não sai',
        () async {
      final adm = await admin();
      final client = await login();
      final id = await newProduct(adm);
      final created = (await call('GET', '/admin/products/$id', token: adm)).body!;
      expect(((created['sizes'] as List)[1] as Map)['loss'], isTrue, reason: 'custo acima do preço avisa prejuízo');
      final list = (await call('GET', '/products', token: client)).body!['items'] as List;
      expect(list.any((p) => (p as Map)['id'] == id), isTrue);

      await call('PUT', '/admin/products/$id', token: adm, body: {'status': 'unavailable'});
      await clearCart(client);
      final add = await addToCart(client, id, size: 'S');
      expect((add.statusCode, code(add)), (422, 'product_unavailable'), reason: '${add.body}');

      await call('PUT', '/admin/products/$id', token: adm, body: {'status': 'archived'});
      final after = (await call('GET', '/products', token: client)).body!['items'] as List;
      expect(after.any((p) => (p as Map)['id'] == id), isFalse);

      final sold = await call('DELETE', '/admin/products/p_americano', token: adm);
      expect((sold.statusCode, code(sold)), (409, 'product_sold'));
      final fresh = await newProduct(adm);
      expect((await call('DELETE', '/admin/products/$fresh', token: adm)).statusCode, 204);
    });

    test('regra 3: mudar o preço não muda o pedido já pago', () async {
      final adm = await admin();
      final client = await login();
      final before = (await call('GET', '/orders/ord_1002', token: client)).body!;
      final product = (await call('GET', '/admin/products/p_americano', token: adm)).body!;
      final sizes = [
        for (final s in (product['sizes'] as List).cast<Map>())
          {'code': s['code'], 'price': (s['price'] as num) + 1, 'cost': s['cost']},
      ];
      expect((await call('PUT', '/admin/products/p_americano', token: adm, body: {'sizes': sizes})).statusCode, 200);
      final after = (await call('GET', '/orders/ord_1002', token: client)).body!;
      expect(after['total'], before['total']);
      // Volta o preço (a bateria por HTTP roda sem reset entre os testes).
      await call('PUT', '/admin/products/p_americano', token: adm, body: {
        'sizes': [
          for (final s in (product['sizes'] as List).cast<Map>()) {'code': s['code'], 'price': s['price'], 'cost': s['cost']},
        ],
      });
    });

    test('regras 4 e 5: cupom por tipo e tamanho; cupom usado travado', () async {
      final adm = await admin();
      final client = await login();
      final codeText = 'GR${suffix()}';
      final created = await call('POST', '/admin/coupons', token: adm, body: {
        'code': codeText,
        'kind': 'percent',
        'value': 15,
        'startsAt': DateTime.now().toUtc().subtract(const Duration(hours: 1)).toIso8601String(),
        'endsAt': DateTime.now().toUtc().add(const Duration(days: 30)).toIso8601String(),
        'rule': '15% nos lattes grandes',
        'compatibility': {
          'categories': ['latte'],
          'sizes': ['L'],
          'products': <String>[],
        },
      });
      expect(created.statusCode, 201, reason: '${created.body}');
      final taken = await call('POST', '/admin/coupons', token: adm, body: {
        'code': codeText,
        'kind': 'fixed',
        'value': 1,
        'startsAt': DateTime.now().toUtc().toIso8601String(),
        'endsAt': DateTime.now().toUtc().add(const Duration(days: 1)).toIso8601String(),
        'rule': 'Repetido',
      });
      expect((taken.statusCode, code(taken)), (409, 'coupon_code_taken'));

      await clearCart(client);
      await call('DELETE', '/me/cart/coupon', token: client);
      await addToCart(client, 'p_caffe_mocha', size: 'L');
      final ok = await call('PUT', '/me/cart/coupon', token: client, body: {'code': codeText});
      expect(ok.statusCode, 200, reason: 'latte L participa: ${ok.body}');
      await call('DELETE', '/me/cart/coupon', token: client);
      await clearCart(client);
      await addToCart(client, 'p_caffe_mocha', size: 'M');
      final no = await call('PUT', '/me/cart/coupon', token: client, body: {'code': codeText});
      expect((no.statusCode, code(no)), (422, 'coupon_no_products'));
      await clearCart(client);

      final cafe10 = (await call('GET', '/admin/coupons/cp_cafe10', token: adm)).body!;
      expect(cafe10['locked'], isTrue, reason: 'o CAFE10 do seed já foi usado');
      final locked = await call('PUT', '/admin/coupons/cp_cafe10', token: adm, body: {'value': 50});
      expect((locked.statusCode, code(locked)), (409, 'coupon_locked'));
      final shorter = DateTime.parse(cafe10['endsAt'] as String).subtract(const Duration(days: 1));
      final shorten = await call('PUT', '/admin/coupons/cp_cafe10', token: adm, body: {'endsAt': shorter.toIso8601String()});
      expect(shorten.statusCode, 200, reason: '${shorten.body}');
      await call('PUT', '/admin/coupons/cp_cafe10', token: adm, body: {'endsAt': cafe10['endsAt']});
    });

    test('regra 6: taxas pedem a senha a cada salvamento; base maior que o teto → 400', () async {
      final adm = await admin();
      final fees = (await call('GET', '/admin/fees', token: adm)).body!;
      final body = {for (final k in const ['deliveryBase', 'deliveryBaseKm', 'deliveryPerKm', 'deliveryMax', 'cancellationPercent']) k: fees[k]};
      final none = await call('PUT', '/admin/fees', token: adm, body: body);
      expect((none.statusCode, code(none)), (403, 'reauth_required'));
      final wrong = await call('PUT', '/admin/fees', token: adm, body: body, headers: {'X-Admin-Password': 'errada000'});
      expect((wrong.statusCode, code(wrong)), (403, 'reauth_required'));
      final bad = await call('PUT', '/admin/fees',
          token: adm, body: {...body, 'deliveryBase': 20, 'deliveryMax': 10}, headers: {'X-Admin-Password': demoPassword});
      expect(bad.statusCode, 400);
      final saved = await call('PUT', '/admin/fees',
          token: adm, body: {...body, 'cancellationPercent': 12}, headers: {'X-Admin-Password': demoPassword});
      expect((saved.statusCode, saved.body!['cancellationPercent'], saved.body!['updatedBy']), (200, 12, 'admin'));
      await call('PUT', '/admin/fees', token: adm, body: body, headers: {'X-Admin-Password': demoPassword});
    });

    test('regras 7 e 8: fila por prioridade; não entregue estorna tudo; a segunda decisão → 409', () async {
      final adm = await admin();
      final client = await login();
      await clearCart(client);
      final id = (await placeOrder(client, deliverOrder())).body!['id'] as String;
      for (var i = 0; i < 4; i++) {
        await call('POST', '/demo/orders/$id/advance', token: adm);
      }
      await call('POST', '/orders/$id/received', token: client);
      await call('POST', '/demo/orders/$id/courier', token: adm, body: {'mark': 'absent'});
      final queue = ((await call('GET', '/admin/reviews', token: adm)).body!['items'] as List).cast<Map>();
      final mine = queue.firstWhere((q) => q['orderId'] == id);
      expect(mine['reason'], 'divergence');
      final priorities = [for (final q in queue) q['priority'] as int];
      expect(priorities, [...priorities]..sort());

      final detail = (await call('GET', '/admin/reviews/$id', token: adm)).body!;
      expect(detail['courierMark'], 'absent');
      final first = await call('POST', '/admin/reviews/$id/decision',
          token: adm, body: {'decision': 'not_delivered', 'note': 'Cliente disse que não recebeu.'});
      expect(first.statusCode, 200, reason: '${first.body}');
      expect((first.body!['order'] as Map)['status'], 'cancelled');
      final second = await call('POST', '/admin/reviews/$id/decision',
          token: adm, body: {'decision': 'confirm_delivery', 'note': 'De novo.'});
      expect((second.statusCode, code(second)), (409, 'review_already_decided'));
    });

    test('regras 9 e 10: escrita vai ao registro; cliente recebe 403', () async {
      final adm = await admin();
      final client = await login();
      final id = await newProduct(adm);
      final audit = ((await call('GET', '/admin/audit', token: adm)).body!['items'] as List).cast<Map>();
      expect(audit.any((a) => a['action'] == 'product.create' && a['targetId'] == id), isTrue);
      for (final path in const ['/admin/products', '/admin/coupons', '/admin/fees', '/admin/reviews', '/admin/extras']) {
        final r = await call('GET', path, token: client);
        expect((r.statusCode, code(r)), (403, 'forbidden'), reason: path);
      }
      await call('DELETE', '/admin/products/$id', token: adm);
    });
  });

  group('conta em análise e bloqueada 1.6.0 (030)', () {
    Future<ContractResponse> signIn(String email, String password) =>
        call('POST', '/auth/login', body: {'email': email, 'password': password});

    test('regra 1: em análise com a senha certa → 403 sem motivo; senha errada → 401', () async {
      final ok = await signIn('cliente_analise@coffee.dev', demoPassword);
      expect((ok.statusCode, code(ok)), (403, 'account_under_review'));
      expect((ok.body!['error'] as Map)['details'], isNull);
      final wrong = await signIn('cliente_analise@coffee.dev', 'errada123');
      expect((wrong.statusCode, code(wrong)), (401, 'invalid_credentials'));
    });

    test('regra 2: bloqueada com a senha certa → 403 com o motivo; senha errada → 401', () async {
      final ok = await signIn('cliente_bloqueado@coffee.dev', demoPassword);
      expect((ok.statusCode, code(ok)), (403, 'account_suspended'));
      expect(((ok.body!['error'] as Map)['details'] as Map)['reason'], 'Uso indevido de cupons');
      final wrong = await signIn('cliente_bloqueado@coffee.dev', 'errada123');
      expect((wrong.statusCode, code(wrong)), (401, 'invalid_credentials'));
    });

    test('regras 3 e 4: o token da conta em análise recebe 403 e acaba; bloqueada vence; ativa entra de novo', () async {
      final token = await login();
      await target.setStatus!(demoEmail, 'under_review');
      final me = await call('GET', '/me', token: token);
      expect((me.statusCode, code(me)), (403, 'account_under_review'));
      await target.setStatus!(demoEmail, 'suspended', reason: 'Teste da bateria');
      final blocked = await signIn(demoEmail, demoPassword);
      expect((blocked.statusCode, code(blocked)), (403, 'account_suspended'));
      await target.setStatus!(demoEmail, 'active');
      final old = await call('GET', '/me', token: token);
      expect(old.statusCode, 401, reason: 'as sessões da conta foram encerradas');
      expect((await call('GET', '/me', token: await login())).statusCode, 200);
    }, skip: target.setStatus == null ? 'sem troca de situação no alvo' : false);
  });

  group('adm pessoas 1.6.0 (026)', () {
    const pwd = {'X-Admin-Password': demoPassword};

    /// Conta nova (cliente, sem pedidos): id, e-mail e token.
    Future<({String id, String email, String token})> fresh() async {
      final body = newAccount();
      final r = await call('POST', '/auth/register', body: body);
      expect(r.statusCode, 201, reason: '${r.body}');
      return (
        id: (r.body!['user'] as Map)['id'] as String,
        email: body['email'] as String,
        token: r.body!['token'] as String,
      );
    }

    Future<ContractResponse> signIn(String email) =>
        call('POST', '/auth/login', body: {'email': email, 'password': 'cafe1234'});

    test('regras 1 e 2: busca por e-mail acha; "%" é texto; ficha sem segredos', () async {
      final adm = await admin();
      final found = await call('GET', '/admin/users', token: adm, query: {'q': demoEmail});
      final items = (found.body!['items'] as List).cast<Map>();
      expect(items.any((u) => u['email'] == demoEmail), isTrue);
      final percent = await call('GET', '/admin/users', token: adm, query: {'q': '%'});
      expect(percent.body!['items'], isEmpty, reason: 'curinga como texto');
      final detail = (await call('GET', '/admin/users/${items.first['id']}', token: adm)).body!;
      for (final secret in const ['password', 'passwordHash', 'token', 'cards', 'address']) {
        expect(detail.containsKey(secret), isFalse, reason: secret);
      }
      expect(detail['hasPassword'], isTrue);
    });

    test('regras 3 e 5: suspender pede senha; sessões acabam; login mostra o motivo; reativar volta', () async {
      final adm = await admin();
      final u = await fresh();
      final none = await call('POST', '/admin/users/${u.id}/suspend', token: adm, body: {'reason': 'Teste'});
      expect((none.statusCode, code(none)), (403, 'reauth_required'));
      final ok = await call('POST', '/admin/users/${u.id}/suspend',
          token: adm, body: {'reason': 'Uso indevido de cupons'}, headers: pwd);
      expect((ok.statusCode, ok.body!['status']), (200, 'suspended'));
      expect((await call('GET', '/me', token: u.token)).statusCode, 401);
      final blocked = await signIn(u.email);
      expect((blocked.statusCode, code(blocked)), (403, 'account_suspended'));
      expect(((blocked.body!['error'] as Map)['details'] as Map)['reason'], 'Uso indevido de cupons');
      final wrong = await call('POST', '/auth/login', body: {'email': u.email, 'password': 'errada123'});
      expect(wrong.statusCode, 401);
      final back = await call('POST', '/admin/users/${u.id}/reactivate', token: adm, headers: pwd);
      expect((back.statusCode, back.body!['status']), (200, 'active'));
      expect((await signIn(u.email)).statusCode, 200);
    });

    test('regra 4: conta ADM não se suspende; pedido em andamento recusa', () async {
      final adm = await admin();
      final me = (await call('GET', '/me', token: adm)).body!;
      final self = await call('POST', '/admin/users/${me['id']}/suspend', token: adm, body: {'reason': 'x'}, headers: pwd);
      expect((self.statusCode, code(self)), (409, 'target_is_admin'));
      final u = await fresh();
      await call('PUT', '/me/address', token: u.token, body: {
        'cep': '77001-002', 'street': 'Avenida JK', 'district': 'Plano Diretor Sul', 'block': 'Quadra 104 Norte', 'lot': 'Lote 10',
      });
      final placed = await placeOrder(u.token, deliverOrder());
      if (placed.statusCode == 201) {
        final busy = await call('POST', '/admin/users/${u.id}/suspend', token: adm, body: {'reason': 'x'}, headers: pwd);
        expect((busy.statusCode, code(busy)), (409, 'order_in_progress'));
      }
    });

    test('regras 6 e 7: tornar ADM entra no painel; nunca sem ADM ativo; conta Google recebe o código', () async {
      final adm = await admin();
      final u = await fresh();
      final made = await call('PUT', '/admin/users/${u.id}/role', token: adm, body: {'role': 'adm'}, headers: pwd);
      expect((made.statusCode, made.body!['role'], made.body!['codeSent']), (200, 'adm', false));
      final asAdmin = (await signIn(u.email)).body!['token'] as String;
      expect((await call('GET', '/admin/dashboard', token: asAdmin)).statusCode, 200);
      await call('PUT', '/admin/users/${u.id}/role', token: adm, body: {'role': 'cliente'}, headers: pwd);
      final me = (await call('GET', '/me', token: adm)).body!;
      final last = await call('PUT', '/admin/users/${me['id']}/role', token: adm, body: {'role': 'cliente'}, headers: pwd);
      expect((last.statusCode, code(last)), (409, 'last_admin'));

      final bia = ((await call('GET', '/admin/users', token: adm, query: {'q': 'bia'})).body!['items'] as List)
          .cast<Map>()
          .firstWhere((x) => (x['email'] as String).startsWith('bia'));
      final google = await call('PUT', '/admin/users/${bia['id']}/role', token: adm, body: {'role': 'adm'}, headers: pwd);
      expect((google.statusCode, google.body!['codeSent']), (200, true));
      await call('PUT', '/admin/users/${bia['id']}/role', token: adm, body: {'role': 'cliente'}, headers: pwd);
    });

    test('030 T007: colocar em análise e encerrar', () async {
      final adm = await admin();
      final u = await fresh();
      final r = await call('POST', '/admin/users/${u.id}/review', token: adm, body: {'note': 'Conferir pedidos'}, headers: pwd);
      expect((r.statusCode, r.body!['status'], r.body!['reviewNote']), (200, 'under_review', 'Conferir pedidos'));
      expect((await call('GET', '/me', token: u.token)).statusCode, 401);
      final login = await signIn(u.email);
      expect((login.statusCode, code(login)), (403, 'account_under_review'));
      final end = await call('POST', '/admin/users/${u.id}/review/end', token: adm, headers: pwd);
      expect((end.statusCode, end.body!['status']), (200, 'active'));
      expect((await signIn(u.email)).statusCode, 200);
    });

    test('regra 8: bloquear tira do público e da média; destacar troca; excluir apaga', () async {
      final adm = await admin();
      final client = await login();
      final list = ((await call('GET', '/admin/ratings', token: adm)).body!['items'] as List).cast<Map>();
      final a = list.first;
      final pid = a['productId'] as String;
      Future<Map> public() async => (await call('GET', '/products/$pid/reviews', token: client, query: {'limit': '20'})).body!;
      final before = await public();
      final blocked = await call('POST', '/admin/ratings/${a['id']}/block', token: adm, body: {'reason': 'Ofensivo'});
      expect((blocked.statusCode, blocked.body!['blocked']), (200, true));
      final hidden = await public();
      expect(hidden['total'], (before['total'] as int) - 1);
      expect((hidden['items'] as List).any((i) => (i as Map)['id'] == a['id']), isFalse);
      await call('POST', '/admin/ratings/${a['id']}/unblock', token: adm);
      expect((await public())['total'], before['total']);

      final same = list.where((r) => r['productId'] == pid).toList();
      await call('POST', '/admin/ratings/${same.first['id']}/feature', token: adm);
      final top = await public();
      expect(((top['items'] as List).first as Map)['id'], same.first['id']);
      expect(((top['items'] as List).first as Map)['featured'], isTrue);
      if (same.length > 1) {
        await call('POST', '/admin/ratings/${same[1]['id']}/feature', token: adm);
        final featured = ((await call('GET', '/admin/ratings', token: adm, query: {'productId': pid, 'featured': 'true'})).body!['items'] as List);
        expect(featured.length, 1, reason: 'um destaque por café');
      }

      final del = await call('DELETE', '/admin/ratings/${list.last['id']}', token: adm);
      expect(del.statusCode, 204);
      expect((await call('DELETE', '/admin/ratings/${list.last['id']}', token: adm)).statusCode, 404);
    });

    test('regra 9: cliente recebe 403 em toda rota da fatia; ações na auditoria', () async {
      final adm = await admin();
      final client = await login();
      for (final path in const ['/admin/users', '/admin/couriers', '/admin/ratings', '/admin/beans']) {
        final r = await call('GET', path, token: client);
        expect((r.statusCode, code(r)), (403, 'forbidden'), reason: path);
      }
      final u = await fresh();
      await call('POST', '/admin/users/${u.id}/unlock', token: adm);
      final audit = ((await call('GET', '/admin/audit', token: adm)).body!['items'] as List).cast<Map>();
      expect(audit.any((a) => a['action'] == 'user.unlock' && a['targetId'] == u.id), isTrue);
    });
  });

  group('adm monitoramento 1.6.0 (027)', () {
    const routes = ['/admin/dashboard/summary', '/admin/dashboard/rankings', '/admin/dashboard/regions', '/admin/status'];
    const periods = ['today', '7d', '30d'];

    Future<Map> get(String path, [Map<String, String> query = const {}]) async {
      final r = await call('GET', path, token: await admin(), query: query);
      expect(r.statusCode, 200, reason: '$path $query ${r.body}');
      return r.body!;
    }

    Future<Map<String, Map>> summaries() async => {for (final p in periods) p: await get('/admin/dashboard/summary', {'period': p})};

    int cents(Object? v) => ((v as num) * 100).round();

    /// Custo do tamanho M de [product] agora (o pedido guarda o custo do momento da compra).
    Future<int> costM(String product) async {
      final p = await get('/admin/products/$product');
      return cents((p['sizes'] as List).cast<Map>().firstWhere((s) => s['code'] == 'M')['cost']);
    }

    int units(Map rankings, String product) =>
        ((rankings['mostOrdered'] as List).cast<Map>().where((r) => r['productId'] == product).firstOrNull?['units'] as int?) ?? 0;

    test('regra 1: o resumo bate com a soma direta do pedido novo em Hoje, 7 e 30 dias; lucro e série fecham', () async {
      final token = await login();
      final before = await summaries();
      final rankBefore = await get('/admin/dashboard/rankings');
      final regionBefore = await get('/admin/dashboard/regions');
      final cost = await costM('p_caffe_mocha') * 2;
      final r = await placeOrder(token, deliverOrder(quantity: 2));
      expect(r.statusCode, 201, reason: '${r.body}');
      expect((r.body!['payment'] as Map?)?['status'] ?? 'approved', 'approved');
      final total = cents((r.body!['summary'] as Map)['total']);
      final after = await summaries();
      for (final p in periods) {
        final a = after[p]!, b = before[p]!;
        expect(cents(a['revenue']) - cents(b['revenue']), total, reason: '$p faturamento');
        expect(cents(a['cost']) - cents(b['cost']), cost, reason: '$p custo');
        expect(cents(a['profit']) - cents(b['profit']), total - cost, reason: '$p lucro');
        expect((a['orders'] as int) - (b['orders'] as int), 1, reason: '$p pedidos');
        expect(cents(a['profit']), cents(a['revenue']) - cents(a['refunds']) - cents(a['cost']), reason: '$p fórmula');
        final series = (a['series'] as List).cast<Map>();
        expect(series.length, p == 'today' ? 24 : (p == '7d' ? 7 : 30));
        expect(series.fold<int>(0, (s, x) => s + cents(x['revenue'])), cents(a['revenue']), reason: '$p série');
        expect(series.fold<int>(0, (s, x) => s + cents(x['profit'])), cents(a['profit']), reason: '$p série do lucro');
        expect(cents(a['averageTicket']), ((cents(a['revenue'])) / (a['orders'] as int)).round());
      }
      expect(units(await get('/admin/dashboard/rankings'), 'p_caffe_mocha') - units(rankBefore, 'p_caffe_mocha'), 2);
      int district(Map regions) =>
          ((regions['districts'] as List).cast<Map>().where((d) => d['name'] == 'Plano Diretor Norte').firstOrNull?['orders']
              as int?) ??
          0;
      expect(district(await get('/admin/dashboard/regions')) - district(regionBefore), 1);
    });

    test('regra 2: cancelado antes do preparo fica fora do custo e do "mais pedidos"; depois do preparo, entra', () async {
      final token = await login();
      Future<({int total, int fee, String id})> cancelled({required bool prepared}) async {
        final r = await placeOrder(token, deliverOrder(product: 'p_americano'));
        expect(r.statusCode, 201, reason: '${r.body}');
        final id = r.body!['id'] as String;
        if (prepared) await call('POST', '/demo/orders/$id/advance', token: await admin());
        expect((await call('POST', '/orders/$id/cancel', token: token)).statusCode, 200);
        await call('POST', '/demo/orders/$id/cancellation/settle', token: await admin());
        final refund = await call('POST', '/orders/$id/refund', token: token, headers: {'Idempotency-Key': key()});
        expect(((refund.body!['cancellation'] as Map)['refund'] as Map)['status'], 'refunded');
        final s = r.body!['summary'] as Map;
        return (total: cents(s['total']), fee: cents(s['deliveryFee']), id: id);
      }

      final b = await get('/admin/dashboard/summary');
      final rb = await get('/admin/dashboard/rankings');
      final early = await cancelled(prepared: false);
      final a = await get('/admin/dashboard/summary');
      expect(cents(a['revenue']) - cents(b['revenue']), early.total);
      expect(cents(a['cost']) - cents(b['cost']), 0, reason: 'cancelado antes do preparo: sem custo');
      expect(cents(a['refunds']) - cents(b['refunds']), early.total - early.fee, reason: '100% dos produtos');
      expect(cents(a['retainedFees']) - cents(b['retainedFees']), early.fee, reason: 'a taxa de entrega fica');
      expect(units(await get('/admin/dashboard/rankings'), 'p_americano'), units(rb, 'p_americano'));

      final late = await cancelled(prepared: true);
      final c = await get('/admin/dashboard/summary');
      expect(cents(c['cost']) - cents(a['cost']), await costM('p_americano'), reason: 'o café foi feito');
      expect(cents(c['retainedFees']) - cents(a['retainedFees']), greaterThan(late.fee), reason: 'taxa de cancelamento');
    });

    test('regra 3: mais bem avaliados só com 3 ou mais avaliações visíveis; bloqueada não conta', () async {
      final adm = await admin();
      final best = ((await get('/admin/dashboard/rankings'))['bestRated'] as List).cast<Map>();
      expect(best, isNotEmpty);
      for (final b in best) {
        expect(b['count'] as int, greaterThanOrEqualTo(3));
      }
      final target = best.last;
      final pid = target['productId'] as String;
      final ratings = ((await call('GET', '/admin/ratings', token: adm, query: {'productId': pid})).body!['items'] as List)
          .cast<Map>()
          .where((r) => r['blocked'] != true)
          .toList();
      final toBlock = ratings.take(ratings.length - 2).toList();
      for (final r in toBlock) {
        await call('POST', '/admin/ratings/${r['id']}/block', token: adm, body: {'reason': 'Teste do dashboard'});
      }
      final after = ((await get('/admin/dashboard/rankings'))['bestRated'] as List).cast<Map>();
      expect(after.any((b) => b['productId'] == pid), isFalse, reason: 'só 2 visíveis');
      for (final r in toBlock) {
        await call('POST', '/admin/ratings/${r['id']}/unblock', token: adm);
      }
    });

    test('regra 4: regiões só com bairro, contagens e o centro do bairro; nunca o endereço', () async {
      final r = await get('/admin/dashboard/regions', {'period': '30d'});
      final districts = (r['districts'] as List).cast<Map>();
      expect(districts, isNotEmpty, reason: 'seed com entrega no Plano Diretor Norte');
      for (final d in districts) {
        expect(d.keys.toSet(), {'name', 'orders', 'customers', 'revenue', 'center'});
        if (d['center'] != null) expect((d['center'] as Map).keys.toSet(), {'lat', 'lng'});
      }
      expect((r['pickUp'] as Map).keys.toSet(), {'orders', 'customers', 'revenue'});
      final text = jsonEncode(r);
      for (final leak in const ['Alameda', 'Quadra', 'Lote', 'address', 'userId', 'ord_']) {
        expect(text.contains(leak), isFalse, reason: leak);
      }
    });

    test('regra 5: datas inválidas, fim antes do início, mais de 366 dias ou período estranho → 400', () async {
      final adm = await admin();
      for (final q in const [
        {'period': 'custom', 'from': '2026-13-40', 'to': '2026-12-01'},
        {'period': 'custom', 'from': '2026-12-01', 'to': '2026-11-01'},
        {'period': 'custom', 'from': '2016-01-01', 'to': '2026-01-01'},
        {'period': 'custom', 'from': '2026-11-01'},
        {'period': "' OR 1=1"},
        {'period': 'today', 'from': '2026-11-01'},
        {'period': 'custom', 'from': "2026-11-01' OR '1'='1", 'to': '2026-11-02'},
        {'cidade': 'Palmas'},
      ]) {
        for (final path in routes.take(3)) {
          final r = await call('GET', path, token: adm, query: q);
          expect((r.statusCode, code(r)), (400, 'validation_error'), reason: '$path $q');
        }
      }
      final ok = await get('/admin/dashboard/summary', {'period': 'custom', 'from': '2026-11-01', 'to': '2026-11-30'});
      expect(((ok['series'] as List).length, ok['granularity']), (30, 'day'));
    });

    test('regra 6: status com servidor, banco, mapa, CEP e os simulados; erros só com código e contagem', () async {
      await call('GET', '/admin/status', token: await login()); // um 403 forbidden para a contagem
      final s = await get('/admin/status');
      final services = (s['services'] as List).cast<Map>();
      expect(services.map((x) => x['id']).toSet(), {'server', 'database', 'map', 'cep', 'payment', 'pix', 'nfce', 'email'});
      for (final x in services) {
        expect(const {'ok', 'slow', 'fallback', 'down'}.contains(x['state']), isTrue);
      }
      expect(services.firstWhere((x) => x['id'] == 'database')['state'], isNot('down'));
      for (final id in const ['payment', 'pix']) {
        expect(services.firstWhere((x) => x['id'] == id)['simulated'], isTrue, reason: id);
      }
      expect(s['contractVersion'], contract.version);
      final errors = (s['errors24h'] as List).cast<Map>();
      for (final e in errors) {
        expect(e.keys.toSet(), {'code', 'count'});
      }
      expect(errors.any((e) => e['code'] == 'forbidden'), isTrue);
    });

    test('regra 7: cliente recebe 403 em toda rota da fatia', () async {
      final client = await login();
      for (final path in routes) {
        final r = await call('GET', path, token: client);
        expect((r.statusCode, code(r)), (403, 'forbidden'), reason: path);
      }
    });
  });

  group('entregador 1.6.0 (028)', () {
    const courierEmail = 'entregador@coffee.dev';
    var markSeq = 0;

    /// UUID v4 válido e único na rodada.
    String uuid() {
      final hex = (DateTime.now().microsecondsSinceEpoch * 1000 + markSeq++).toRadixString(16).padLeft(12, '0');
      final tail = hex.substring(hex.length - 12);
      return '00000000-0000-4000-8000-$tail';
    }

    Future<String> courier() => login(courierEmail);

    /// Pedido de entrega da Ana já esperando o entregador.
    Future<String> awaiting(String client) async {
      final r = await placeOrder(client, deliverOrder());
      expect(r.statusCode, 201, reason: '${r.body}');
      final id = r.body!['id'] as String;
      for (var i = 0; i < 2; i++) {
        await call('POST', '/demo/orders/$id/advance', token: await admin());
      }
      expect((await call('GET', '/orders/$id', token: client)).body!['status'], 'awaiting_courier');
      return id;
    }

    Future<ContractResponse> mark(String token, String id, String kind, [String? markId]) => call(
        'POST', '/courier/deliveries/$id/marks',
        token: token, body: {'markId': markId ?? uuid(), 'kind': kind, 'at': DateTime.now().toUtc().toIso8601String()});

    /// Pega e sai para entrega.
    Future<String> onTheWay(String courierToken, String client) async {
      final id = await awaiting(client);
      expect((await call('POST', '/courier/deliveries/$id/take', token: courierToken)).statusCode, 200);
      expect((await call('POST', '/courier/trip/start', token: courierToken)).statusCode, 200);
      return id;
    }

    /// Devolve as entregas ainda não iniciadas e fecha as outras como recebidas (limite de 3 livre).
    Future<void> clear(String courierToken) async {
      final items = ((await call('GET', '/courier/deliveries', token: courierToken)).body!['items'] as List).cast<Map>();
      for (final d in items) {
        final id = d['orderId'] as String;
        if (d['status'] == 'awaiting_courier') {
          await call('POST', '/courier/deliveries/$id/return', token: courierToken);
        } else {
          if (d['status'] == 'on_the_way') await mark(courierToken, id, 'arrived');
          if (d['mark'] == null) await mark(courierToken, id, 'received');
        }
      }
    }

    test('regras 1 e 2: só o entregador entra; disponíveis sem nome nem endereço', () async {
      for (final t in [await login(), await admin()]) {
        final r = await call('GET', '/courier/available', token: t);
        expect((r.statusCode, code(r)), (403, 'forbidden'));
      }
      final c = await courier();
      final r = await call('GET', '/courier/available', token: c);
      expect(r.statusCode, 200);
      final items = (r.body!['items'] as List).cast<Map>();
      expect(items, isNotEmpty, reason: 'seed com pedidos esperando entregador');
      for (final i in items) {
        expect(i.keys.toSet(), {'orderId', 'district', 'distanceM', 'itemCount', 'waitingMinutes'});
      }
      final text = jsonEncode(r.body);
      for (final leak in const ['Bia', 'Caio', 'Ana', 'Rua 1', 'Quadra', 'Lote', 'customer']) {
        expect(text.contains(leak), isFalse, reason: leak);
      }
    });

    test('regra 3: pegar é de um só; o quarto passa do limite; devolver antes de sair', () async {
      final client = await login();
      final c = await courier();
      await clear(c);
      final ids = [for (var i = 0; i < 4; i++) await awaiting(client)];
      for (final id in ids.take(3)) {
        expect((await call('POST', '/courier/deliveries/$id/take', token: c)).statusCode, 200);
      }
      final fourth = await call('POST', '/courier/deliveries/${ids[3]}/take', token: c);
      expect((fourth.statusCode, code(fourth)), (409, 'courier_limit'));
      expect((await call('POST', '/courier/deliveries/${ids[0]}/return', token: c)).statusCode, 204);
      expect((await call('POST', '/courier/deliveries/${ids[3]}/take', token: c)).statusCode, 200);

      // Outro entregador tentando a mesma entrega.
      final other = newAccount();
      final reg = await call('POST', '/auth/register', body: other);
      final otherId = (reg.body!['user'] as Map)['id'] as String;
      await call('PUT', '/admin/users/$otherId/role',
          token: await admin(), body: {'role': 'entregador'}, headers: {'X-Admin-Password': demoPassword});
      final otherToken = (await call('POST', '/auth/login', body: {'email': other['email'], 'password': other['password']}))
          .body!['token'] as String;
      final taken = await call('POST', '/courier/deliveries/${ids[3]}/take', token: otherToken);
      expect((taken.statusCode, code(taken)), (409, 'already_taken'));
      await clear(c);
    });

    test('regras 4 e 5: iniciar avisa o cliente; GPS dentro vira "gps" no mapa; fora ou pulando é ignorado', () async {
      final client = await login();
      final c = await courier();
      await clear(c);
      final id = await onTheWay(c, client);
      expect((await call('GET', '/orders/$id', token: client)).body!['status'], 'on_the_way');
      final notes = ((await call('GET', '/me/notifications', token: client)).body!['items'] as List).cast<Map>();
      expect(notes.any((n) => (n['link'] as Map)['orderId'] == id && n['type'] == 'out_for_delivery'), isTrue);

      final now = DateTime.now().toUtc();
      Future<ContractResponse> pos(double lat, double lng, DateTime at) =>
          call('POST', '/courier/position', token: c, body: {'lat': lat, 'lng': lng, 'at': at.toIso8601String()});
      final outside = await pos(-23.55, -46.63, now);
      expect((outside.statusCode, outside.body!['ignored']), (202, true));
      expect((await pos(-10.1850, -48.3330, now)).statusCode, 204);
      final jump = await pos(-10.3345, -48.2926, now.add(const Duration(seconds: 1)));
      expect((jump.statusCode, jump.body!['ignored']), (202, true), reason: '17 km em 1 s');
      final map = (await call('GET', '/orders/$id/map', token: client)).body!;
      expect((map['courier'] as Map)['source'], 'gps');
      final bad = await call('POST', '/courier/position', token: c, body: {'lat': 'x', 'lng': -48.3, 'at': 'ontem'});
      expect(bad.statusCode, 400);
      await clear(c);
    });

    test('regras 6 e 9: Cheguei → na porta; recebeu + "Recebi" conclui; mesmo markId não marca de novo', () async {
      final client = await login();
      final c = await courier();
      await clear(c);
      final id = await onTheWay(c, client);
      final markId = uuid();
      final first = await mark(c, id, 'arrived', markId);
      expect((first.statusCode, first.body!['status']), (200, 'at_door'));
      final again = await mark(c, id, 'arrived', markId);
      expect((again.statusCode, again.body!['status']), (200, 'at_door'), reason: 'mesma resposta');
      final twice = await mark(c, id, 'arrived');
      expect((twice.statusCode, code(twice)), (409, 'invalid_transition'));
      expect((await mark(c, id, 'received')).statusCode, 200);
      await call('POST', '/orders/$id/received', token: client);
      expect((await call('GET', '/orders/$id', token: client)).body!['status'], 'completed');
    });

    test('regra 7: ausente não cancela; revisão grupo 2; Tentar de novo; depois do "Recebi", divergência', () async {
      final client = await login();
      final c = await courier();
      await clear(c);
      final id = await onTheWay(c, client);
      await mark(c, id, 'arrived');
      final absent = await mark(c, id, 'absent');
      expect((absent.body!['status'], absent.body!['retryAvailable']), ('at_door', true));
      final queue = ((await call('GET', '/admin/reviews', token: await admin())).body!['items'] as List).cast<Map>();
      final review = queue.firstWhere((r) => r['orderId'] == id);
      expect((review['reason'], review['priority']), ('absent', 2));
      final retry = await mark(c, id, 'retry');
      expect(retry.body!['status'], 'on_the_way');

      await mark(c, id, 'arrived');
      await call('POST', '/orders/$id/received', token: client);
      await mark(c, id, 'absent');
      final divergence = ((await call('GET', '/admin/reviews', token: await admin())).body!['items'] as List)
          .cast<Map>()
          .firstWhere((r) => r['orderId'] == id);
      expect((divergence['reason'], divergence['priority']), ('divergence', 1));
      expect((await call('GET', '/orders/$id', token: client)).body!['status'], 'delivered');
    });

    test('regras 8 e 10: recusado cancela; concluída some das entregas e o histórico só traz data, bairro e resultado',
        () async {
      final client = await login();
      final c = await courier();
      await clear(c);
      final id = await onTheWay(c, client);
      await mark(c, id, 'arrived');
      final refused = await mark(c, id, 'refused');
      expect(refused.body!['status'], 'cancelled');
      expect((refused.body!['customerFirstName'], refused.body!['address']), (null, null));
      final mine = ((await call('GET', '/courier/deliveries', token: c)).body!['items'] as List).cast<Map>();
      expect(mine.any((d) => d['orderId'] == id), isFalse);
      final history = ((await call('GET', '/courier/history', token: c)).body!['items'] as List).cast<Map>();
      expect(history, isNotEmpty);
      for (final h in history) {
        expect(h.keys.toSet(), {'date', 'district', 'result'});
      }
      expect(history.first['result'], 'refused');
    });

    test('regra 11: ADM designa → "Designada pelo ADM"; o limite de 3 vale; cliente não designa', () async {
      final client = await login();
      final c = await courier();
      await clear(c);
      final me = (await call('GET', '/me', token: c)).body!['id'] as String;
      final ids = [for (var i = 0; i < 4; i++) await awaiting(client)];
      final adm = await admin();
      for (final id in ids.take(3)) {
        final r = await call('POST', '/admin/orders/$id/courier', token: adm, body: {'courierId': me});
        expect(r.statusCode, 200, reason: '${r.body}');
        expect(((r.body!['assignedCourier'] as Map)['assignedByAdmin']), isTrue);
      }
      final over = await call('POST', '/admin/orders/${ids[3]}/courier', token: adm, body: {'courierId': me});
      expect((over.statusCode, code(over)), (409, 'courier_limit'));
      final mine = ((await call('GET', '/courier/deliveries', token: c)).body!['items'] as List).cast<Map>();
      expect(mine.where((d) => ids.contains(d['orderId'])).every((d) => d['assignedByAdmin'] == true), isTrue);
      final denied = await call('POST', '/admin/orders/${ids[3]}/courier', token: client, body: {'courierId': me});
      expect(denied.statusCode, 403);
      final notCourier = await call('POST', '/admin/orders/${ids[3]}/courier',
          token: adm, body: {'courierId': (await call('GET', '/me', token: client)).body!['id']});
      expect((notCourier.statusCode, code(notCourier)), (409, 'courier_inactive'));
      await clear(c);
    });

    test('T016: decisões do "Cliente ausente" na revisão; "Aguardar nova tentativa" volta a sair para entrega', () async {
      final client = await login();
      final c = await courier();
      await clear(c);
      final id = await onTheWay(c, client);
      await mark(c, id, 'arrived');
      await mark(c, id, 'absent');
      final adm = await admin();
      final item = ((await call('GET', '/admin/reviews', token: adm)).body!['items'] as List)
          .cast<Map>()
          .firstWhere((r) => r['orderId'] == id);
      expect((item['decisions'] as List).toSet(), {'wait_retry', 'confirm_delivery', 'cancel_refund', 'refund_all'});
      final r = await call('POST', '/admin/reviews/$id/decision', token: adm, body: {'decision': 'wait_retry', 'note': 'Ligar antes'});
      expect(r.statusCode, 200, reason: '${r.body}');
      expect((await call('GET', '/orders/$id', token: client)).body!['status'], 'on_the_way');
      await clear(c);
    });
  });

  group('chat 1.6.0 (029)', () {
    var seqId = 0;
    String uuid() {
      final hex = (DateTime.now().microsecondsSinceEpoch * 1000 + seqId++).toRadixString(16).padLeft(12, '0');
      return '00000000-0000-4000-9000-${hex.substring(hex.length - 12)}';
    }

    Future<String> courier() => login('entregador@coffee.dev');

    Future<String> placed(String client) async {
      final r = await placeOrder(client, deliverOrder());
      expect(r.statusCode, 201, reason: '${r.body}');
      return r.body!['id'] as String;
    }

    /// Pedido da Ana na rua com o entregador de demonstração.
    Future<String> onTheWay(String client, String courierToken) async {
      final id = await placed(client);
      for (var i = 0; i < 2; i++) {
        await call('POST', '/demo/orders/$id/advance', token: await admin());
      }
      final deliveries = ((await call('GET', '/courier/deliveries', token: courierToken)).body!['items'] as List).cast<Map>();
      for (final d in deliveries.where((d) => d['status'] == 'awaiting_courier')) {
        await call('POST', '/courier/deliveries/${d['orderId']}/return', token: courierToken);
      }
      expect((await call('POST', '/courier/deliveries/$id/take', token: courierToken)).statusCode, 200);
      expect((await call('POST', '/courier/trip/start', token: courierToken)).statusCode, 200);
      return id;
    }

    Future<ContractResponse> send(String token, String path, String body, [String? clientId]) =>
        call('POST', '$path/chat/messages', token: token, body: {'body': body, 'clientMessageId': clientId ?? uuid()});

    test('regras 1 e 9: antes de sair → not_open e 409; retirada não tem chat', () async {
      final client = await login();
      final id = await placed(client);
      final thread = await call('GET', '/orders/$id/chat', token: client);
      expect((thread.statusCode, thread.body!['state']), (200, 'not_open'));
      final r = await send(client, '/orders/$id', 'Oi');
      expect((r.statusCode, code(r)), (409, 'chat_not_open'));
      final pickUp = await placeOrder(client, {...deliverOrder(), 'deliveryType': 'pick_up'}..remove('address'));
      expect(pickUp.statusCode, 201, reason: '${pickUp.body}');
      final none = await call('GET', '/orders/${pickUp.body!['id']}/chat', token: client);
      expect(none.statusCode, 404);
    });

    test('regras 2, 3 e 4: cliente e entregador conversam; after traz só as novas; texto como texto; sem duplicar', () async {
      final client = await login();
      final c = await courier();
      final id = await onTheWay(client, c);
      final first = await send(client, '/orders/$id', '<script>alert(1)</script>');
      expect((first.statusCode, first.body!['body'], first.body!['author']), (201, '<script>alert(1)</script>', 'customer'));
      final seen = (await call('GET', '/courier/deliveries/$id/chat', token: c)).body!;
      expect((seen['state'], (seen['messages'] as List).length), ('open', 1));
      expect((seen['quickReplies'] as List), isNotEmpty);
      final reply = await send(c, '/courier/deliveries/$id', 'Estou a 5 minutos');
      expect((reply.statusCode, reply.body!['author']), (201, 'courier'));
      final after = (await call('GET', '/orders/$id/chat', token: client, query: {'after': first.body!['id'] as String})).body!;
      expect([for (final m in (after['messages'] as List).cast<Map>()) m['body']], ['Estou a 5 minutos']);

      final long = await send(client, '/orders/$id', 'a' * 251);
      expect(long.statusCode, 400);
      final blank = await send(client, '/orders/$id', '   ');
      expect(blank.statusCode, 400);
      final bidi = await send(client, '/orders/$id', '${String.fromCharCode(0x202E)}olá'); // marca de direção (RLO)
      expect(bidi.body!['body'], 'olá');

      final key = uuid();
      final a = await send(client, '/orders/$id', 'Uma vez só', key);
      final b = await send(client, '/orders/$id', 'Uma vez só', key);
      expect(b.body!['id'], a.body!['id']);
      final all = ((await call('GET', '/orders/$id/chat', token: client)).body!['messages'] as List).cast<Map>();
      expect(all.where((m) => m['body'] == 'Uma vez só').length, 1);
    });

    test('regra 5: mais de 10 mensagens por minuto → 429 chat_rate_limited', () async {
      final client = await login();
      final id = await onTheWay(client, await courier());
      var accepted = 0;
      ContractResponse? limited;
      for (var i = 0; i < 11; i++) {
        final r = await send(client, '/orders/$id', 'Mensagem $i');
        if (r.statusCode == 201) {
          accepted++;
        } else {
          limited = r;
          break;
        }
      }
      expect(accepted, lessThanOrEqualTo(10));
      expect((limited?.statusCode, limited == null ? null : code(limited)), (429, 'chat_rate_limited'));
    });

    test('regra 6: outro cliente e entregador redesignado → 404; o novo vê o histórico', () async {
      final client = await login();
      final c = await courier();
      final id = await onTheWay(client, c);
      await send(client, '/orders/$id', 'Portão azul');
      final other = await target.otherUserToken!();
      expect((await call('GET', '/orders/$id/chat', token: other)).statusCode, 404);

      final account = newAccount();
      final reg = await call('POST', '/auth/register', body: account);
      final otherId = (reg.body!['user'] as Map)['id'] as String;
      final adm = await admin();
      await call('PUT', '/admin/users/$otherId/role', token: adm, body: {'role': 'entregador'}, headers: {'X-Admin-Password': demoPassword});
      final assign = await call('POST', '/admin/orders/$id/courier', token: adm, body: {'courierId': otherId});
      expect(assign.statusCode, 200, reason: '${assign.body}');
      expect((await call('GET', '/courier/deliveries/$id/chat', token: c)).statusCode, 404);
      final newToken = (await call('POST', '/auth/login', body: {'email': account['email'], 'password': account['password']}))
          .body!['token'] as String;
      final history = (await call('GET', '/courier/deliveries/$id/chat', token: newToken)).body!;
      expect((history['messages'] as List).map((m) => (m as Map)['body']), contains('Portão azul'));
    }, skip: target.otherUserToken == null ? 'sem outra conta no alvo' : false);

    test('regras 7 e 8: encerrado → cliente lê, entregador 404, envio 409; ADM lê com registro e não escreve', () async {
      final client = await login();
      final c = await courier();
      final id = await onTheWay(client, c);
      await send(client, '/orders/$id', 'Obrigado!');
      for (final kind in const ['arrived', 'received']) {
        await call('POST', '/courier/deliveries/$id/marks',
            token: c, body: {'markId': uuid(), 'kind': kind, 'at': DateTime.now().toUtc().toIso8601String()});
      }
      await call('POST', '/orders/$id/received', token: client);
      final closed = (await call('GET', '/orders/$id/chat', token: client)).body!;
      expect((closed['state'], (closed['messages'] as List).length), ('closed', 1));
      expect((await call('GET', '/courier/deliveries/$id/chat', token: c)).statusCode, 404);
      final late = await send(client, '/orders/$id', 'Mais uma');
      expect((late.statusCode, code(late)), (409, 'chat_closed'));

      final adm = await admin();
      final list = ((await call('GET', '/admin/chats', token: adm, query: {'order': id.replaceFirst('ord_', '')})).body!['items'] as List)
          .cast<Map>();
      expect(list.single['orderId'], id);
      final read = await call('GET', '/admin/chats/$id', token: adm);
      expect((read.statusCode, (read.body!['messages'] as List).length), (200, 1));
      final audit = ((await call('GET', '/admin/audit', token: adm, query: {'type': 'chat'})).body!['items'] as List).cast<Map>();
      expect(audit.any((a) => a['action'] == 'chat.read' && a['targetId'] == id), isTrue);
      // Sem rota de envio para o ADM (chamada crua: a rota não existe no contrato).
      final write = await api(ContractRequest(
          method: 'POST',
          path: '/admin/chats/$id/messages',
          body: {'body': 'x', 'clientMessageId': uuid()},
          headers: {'Authorization': 'Bearer $adm'}));
      expect(write.statusCode, anyOf(404, 405));
      final bad = await call('GET', '/admin/chats', token: adm, query: {'order': "1' OR '1'='1"});
      expect(bad.statusCode, 400);
      expect((await call('GET', '/admin/chats', token: client)).statusCode, 403);
    });
  });

  // -- fim da onda 5 --
}

/// CRC16-CCITT (polinômio 0x1021, início 0xFFFF) em 4 hexadecimais maiúsculos: o campo 63 do BR
/// Code (015 research R2). Conferido com o vetor "123456789" → 29B1.
String pixCrc16(String payload) {
  var crc = 0xFFFF;
  for (final byte in utf8.encode(payload)) {
    crc ^= byte << 8;
    for (var i = 0; i < 8; i++) {
      crc = (crc & 0x8000) != 0 ? ((crc << 1) ^ 0x1021) & 0xFFFF : (crc << 1) & 0xFFFF;
    }
  }
  return crc.toRadixString(16).toUpperCase().padLeft(4, '0');
}
