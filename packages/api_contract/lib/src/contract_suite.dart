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

/// A bateria única do contrato (1.2.0; spec 001, FR-009): chama as rotas, casos de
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

  // ================================================================ onda 2 (contrato 1.1.0)

  const terms = {'termsVersion': '1.0', 'privacyVersion': '1.0'};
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
          body: {...newAccount(), 'acceptedTerms': {'termsVersion': '0.1', 'privacyVersion': '1.0'}});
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
          token: token, body: {'termsVersion': '1.1', 'privacyVersion': '1.0'});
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

    for (final text in maliciousTexts.where((t) => t != '%' && t != '_')) {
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
}
