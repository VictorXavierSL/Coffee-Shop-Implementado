import 'dart:math';

import 'package:test/test.dart';

import 'contract.dart';
import 'response_validator.dart';

/// Conta de demonstração do seed (001 data-model).
const demoEmail = 'ana@coffee.dev';
const demoPassword = '123456';
const demoUsername = 'ana';

/// Requisição da bateria, sem depender do app (Flutter) nem do servidor.
class ContractRequest {
  ContractRequest({
    required this.method,
    required this.path,
    this.query = const {},
    this.headers = const {},
    this.body,
  });

  /// `GET` ou `POST`.
  final String method;

  /// Caminho sem o prefixo `/v1` (ex.: `/orders/quote`).
  final String path;
  final Map<String, String> query;
  final Map<String, String> headers;
  final Map<String, dynamic>? body;
}

/// Resposta vista pela bateria. Cabeçalhos com o nome em minúsculas.
class ContractResponse {
  ContractResponse(this.statusCode, this.body, [this.headers = const {}]);

  final int statusCode;
  final Map<String, dynamic>? body;
  final Map<String, String> headers;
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
];

/// Nada de SQL, tabela, pilha ou caminho de arquivo nas mensagens (FR-015).
final _leak = RegExp(
  r'(select\s|insert\s|update\s|delete\s|\bfrom\s|\btable\b|stack|exception|\.dart|postgres|syntax|sqlstate)',
  caseSensitive: false,
);

/// A bateria única do contrato 1.0.0 (spec 001, FR-009): chama as 13 rotas, casos de
/// sucesso e cada erro previsto, e confere cada resposta com o [ResponseValidator].
void runContractSuite(ContractTarget target) {
  final contract = ContractDocument.locate();
  final validator = ResponseValidator(contract);
  late ContractCaller api;
  final random = Random();

  setUp(() async {
    await target.prepare?.call();
    api = target.makeClient();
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
      final advance = await call('POST', '/demo/orders/$id/advance', token: other);
      expect((advance.statusCode, code(advance)), (404, 'order_not_found'));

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
      final adv = await call('POST', '/demo/orders/$id/advance', token: token, client: off);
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
      final advanced = await call('POST', '/demo/orders/$id/advance', token: token);
      expect(advanced.body!['status'], 'preparing');
    });

    test('avanço na entrega e na retirada, idempotente em delivered', () async {
      final deliver = (await placeOrder(token, deliverOrder())).body!['id'] as String;
      final seen = <String>[];
      for (var i = 0; i < 4; i++) {
        final r = await call('POST', '/demo/orders/$deliver/advance', token: token);
        seen.add(r.body!['status'] as String);
      }
      expect(seen, ['preparing', 'on_the_way', 'delivered', 'delivered']);

      final pick = (await placeOrder(token, {
        'deliveryType': 'pick_up',
        'paymentMethod': 'debit',
        'items': [
          {'productId': 'p_flat_white', 'size': 'S', 'quantity': 1},
        ],
      }))
          .body!['id'] as String;
      final picked = <String>[];
      for (var i = 0; i < 3; i++) {
        final r = await call('POST', '/demo/orders/$pick/advance', token: token);
        picked.add(r.body!['status'] as String);
      }
      expect(picked, ['preparing', 'delivered', 'delivered']);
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
}
