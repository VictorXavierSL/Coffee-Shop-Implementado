import 'dart:async';
import 'dart:convert';
import 'dart:math';

import '../api/api_client.dart';
import '../api/authorized_api_client.dart';
import '../models/admin_models.dart';
import '../models/models.dart';
import '../utils/card_format.dart';
import '../session/remember_vault.dart';
import '../session/session_store.dart';

/// Repository: traduz JSON da API em modelos de domínio. As cenas (Servers)
/// falam com repositórios, nunca com o [ApiClient] diretamente.

class AuthRepository {
  AuthRepository({required ApiClient api, required SessionStore sessionStore, RememberVault? vault})
      : _api = api,
        _sessionStore = sessionStore,
        _vault = vault ?? const CookieVault();

  final ApiClient _api;
  final SessionStore _sessionStore;
  final RememberVault _vault;

  /// Celular: lembrete no corpo, guardado no cofre. Web: no cookie `HttpOnly`.
  Json get _rememberMode => _vault.storesToken ? const {'remember': 'body'} : const {};

  Future<AuthResult> _keep(Json? json) async {
    final result = AuthResult.fromJson(json!);
    _sessionStore.save(result.session);
    final token = result.rememberToken;
    if (token != null) await _vault.write(token);
    return result;
  }

  /// Recusas em que o aparelho esquece a conta lembrada: conta de equipe (024) e conta em análise ou
  /// bloqueada (030).
  static const forgetsDevice = {'staff_password_only', 'account_under_review', 'account_suspended'};

  /// Conta em análise ou bloqueada (030): apaga a sessão local e o lembrete do aparelho.
  Future<void> forgetAccount() async {
    _sessionStore.clear();
    await _vault.clear();
  }

  /// `POST /auth/login` por e-mail ou usuário (005 US1). Salva a sessão e o lembrete.
  Future<Session> login({required String identifier, required String password}) async =>
      (await _keep(await _api.post('/auth/login', {'identifier': identifier, 'password': password, ..._rememberMode})))
          .session;

  /// `POST /auth/register` (005 US2).
  Future<AuthResult> register({
    required String name,
    required String username,
    required String email,
    required String password,
    required LegalVersions acceptedTerms,
  }) async =>
      _keep(await _api.post('/auth/register', {
        'name': name,
        'username': username,
        'email': email,
        'password': password,
        'acceptedTerms': acceptedTerms.toJson(),
        ..._rememberMode,
      }));

  /// `POST /auth/external` — Google ou Apple (005 US3). Na demonstração o comprovante é fixo
  /// (`demo-google` / `demo-apple`, **simulado**).
  Future<Session> external(AuthProvider provider, {String? grant}) async => (await _keep(await _api.post(
          '/auth/external', {'provider': provider.apiValue, 'grant': grant ?? 'demo-${provider.apiValue}', ..._rememberMode})))
      .session;

  Json get _rememberBody => const {};

  Future<Json> _withToken() async {
    final token = await _vault.read();
    return token == null ? _rememberBody : {'rememberToken': token};
  }

  /// `POST /auth/remembered` — a conta lembrada neste aparelho, ou `null` (`404`).
  Future<RememberedAccount?> remembered() async {
    if (_vault.storesToken && await _vault.read() == null) return null;
    try {
      return RememberedAccount.fromJson((await _api.post('/auth/remembered', await _withToken()))!);
    } on ApiException catch (e) {
      if (e.code == 'remembered_not_found') {
        await _vault.clear();
        return null;
      }
      // 024 FR-002a: conta ADM ou entregador não é lembrada; o aparelho a esquece.
      if (AuthRepository.forgetsDevice.contains(e.code)) await _vault.clear();
      rethrow;
    }
  }

  /// `POST /auth/resume` — entra com a sessão ainda válida do aparelho ("Entrar" da boas-vindas).
  /// `401 session_expired` → tela de senha.
  /// `403 staff_password_only` (024): o aparelho esquece a conta e a pessoa vai ao login completo.
  Future<Session> resume() async {
    try {
      return (await _keep(await _api.post('/auth/resume', await _withToken()))).session;
    } on ApiException catch (e) {
      if (AuthRepository.forgetsDevice.contains(e.code)) await _vault.clear();
      rethrow;
    }
  }

  /// `GET /me` — valida o token salvo e devolve o usuário atual.
  Future<User> me() async {
    final json = await _api.get('/me');
    final user = User.fromJson(json!);
    _sessionStore.updateUser(user);
    return user;
  }

  /// `POST /auth/logout` — encerra a sessão e **esquece o aparelho** (005 FR-018). A sessão local
  /// e o lembrete são apagados mesmo se a API falhar.
  Future<void> logout() async {
    try {
      await _api.post('/auth/logout');
    } on ApiException {
      // Ignorado: o importante é limpar a sessão local.
    } finally {
      _sessionStore.clear();
      await _vault.clear();
    }
  }

  /// `POST /auth/password/forgot` — sempre a mesma resposta, exista a conta ou não.
  Future<void> forgotPassword(String identifier) => _api.post('/auth/password/forgot', {'identifier': identifier});

  /// `POST /auth/password/reset` — `400 invalid_code` para código errado, vencido ou usado.
  Future<void> resetPassword({required String identifier, required String code, required String newPassword}) =>
      _api.post('/auth/password/reset', {'identifier': identifier, 'code': code, 'newPassword': newPassword});

  /// `GET /demo/inbox?to=` — **simulado**: a caixa de e-mails de demonstração (só `DEMO_MODE`).
  Future<List<DemoMessage>> demoInbox(String to) async {
    final json = await _api.get('/demo/inbox', query: {'to': to});
    return ((json?['messages'] as List?) ?? const []).cast<Json>().map(DemoMessage.fromJson).toList();
  }

  /// `PUT /me/avatar` — JPEG ou PNG até 5 MB.
  Future<User> uploadAvatar(List<int> bytes, {required String contentType}) async {
    final response = await _api.send(ApiRequest(
      method: HttpMethod.put,
      path: '/me/avatar',
      headers: {'Content-Type': contentType},
      bytes: bytes,
    ));
    if (!response.isSuccess) throw ApiException.fromResponse(response);
    final user = User.fromJson(response.body!);
    _sessionStore.updateUser(user);
    return user;
  }

  /// `DELETE /me/avatar` — volta às iniciais.
  Future<User> removeAvatar() async {
    final user = User.fromJson((await _api.delete('/me/avatar'))!);
    _sessionStore.updateUser(user);
    return user;
  }

  /// Apaga só a sessão local (sessão expirada, spec 004 B5): o carrinho e o lembrete ficam.
  void clearSession() => _sessionStore.clear();

  bool get hasSession => _sessionStore.hasSession;
  User? get currentUser => _sessionStore.user;
}

/// Termos, Política e Créditos (021-A).
class LegalRepository {
  LegalRepository({required ApiClient api, required SessionStore sessionStore})
      : _api = api,
        _sessionStore = sessionStore;

  final ApiClient _api;
  final SessionStore _sessionStore;

  /// `GET /legal` — versões vigentes (o cadastro manda as que a pessoa aceitou).
  Future<LegalVersions> versions() async => LegalVersions.fromJson((await _api.get('/legal'))!);

  /// `GET /legal/{type}`
  Future<LegalDocument> document(LegalType type) async =>
      LegalDocument.fromJson((await _api.get('/legal/${type.apiValue}'))!);

  /// `POST /me/legal-acceptance` — aceita as versões vigentes. `409 terms_outdated` traz as novas.
  Future<User> accept(LegalVersions versions) async {
    final user = User.fromJson((await _api.post('/me/legal-acceptance', versions.toJson()))!);
    _sessionStore.updateUser(user);
    return user;
  }
}

/// Endereço de entrega (014-A).
class AddressRepository {
  AddressRepository({required ApiClient api, required SessionStore sessionStore})
      : _api = api,
        _sessionStore = sessionStore;

  final ApiClient _api;
  final SessionStore _sessionStore;

  /// `GET /cep/{cep}` — só depois de 8 dígitos.
  Future<CepResult> lookup(String cep) async => CepResult.fromJson((await _api.get('/cep/$cep'))!);

  /// `POST /me/address/locate` (014-B) — ponto provável, sem gravar.
  Future<AddressLocation> locate(DeliveryAddress address) async =>
      AddressLocation.fromJson((await _api.post('/me/address/locate', address.withPoint(null).toRequestJson()))!);

  /// `POST /me/address/preview` (014-B) — trajeto, distância e taxa até o pino, sem gravar.
  Future<RoutePreview> preview(MapPoint point) async =>
      RoutePreview.fromJson((await _api.post('/me/address/preview', {'point': point.toJson()}))!);

  /// `PUT /me/address` — salva e atualiza o usuário da sessão.
  Future<DeliveryAddress> save(DeliveryAddress address) async {
    final saved = DeliveryAddress.fromJson((await _api.put('/me/address', address.toRequestJson()))!);
    final user = _sessionStore.user;
    if (user != null) {
      _sessionStore.updateUser(User(
        id: user.id,
        name: user.name,
        email: user.email,
        memberSince: user.memberSince,
        username: user.username,
        role: user.role,
        avatarUrl: user.avatarUrl,
        address: Address(title: 'Casa', line: saved.formatted),
        provider: user.provider,
        emailConfirmed: user.emailConfirmed,
        termsAccepted: user.termsAccepted,
        deliveryAddress: saved,
      ));
    }
    return saved;
  }
}

/// "E-mail" da caixa de demonstração (005 US6, **simulado**).
class DemoMessage {
  const DemoMessage({required this.subject, required this.body, required this.createdAt});
  final String subject;
  final String body;
  final DateTime createdAt;

  factory DemoMessage.fromJson(Json json) => DemoMessage(
        subject: json['subject'] as String,
        body: json['body'] as String,
        createdAt: DateTime.parse(json['createdAt'] as String),
      );

  /// O código de 6 dígitos do texto, se houver.
  String? get code => RegExp(r'\b\d{6}\b').firstMatch(body)?.group(0);
}

/// `GET /health` (spec 004): consultado na tela sem internet para saber quando a rede voltou.
/// Lança [ApiException] (sem internet, fora do ar ou `503 service_unavailable`).
class HealthRepository {
  HealthRepository({required ApiClient api}) : _api = api;

  final ApiClient _api;

  Future<void> check() async {
    await _api.get('/health');
  }
}

class CatalogRepository {
  CatalogRepository({required ApiClient api}) : _api = api;

  final ApiClient _api;

  /// `GET /categories`
  Future<List<ProductCategory>> categories() async {
    final json = await _api.get('/categories');
    return _items(json).map(ProductCategory.fromJson).toList();
  }

  /// `GET /products?categoryId=&q=`
  Future<List<Product>> products({String? categoryId, String? query}) async {
    final json = await _api.get('/products', query: {
      if (categoryId != null) 'categoryId': categoryId,
      if (query != null && query.trim().isNotEmpty) 'q': query.trim(),
    });
    return _items(json).map(Product.fromJson).toList();
  }

  /// `GET /products/{id}`
  Future<Product> product(String id) async {
    final json = await _api.get('/products/$id');
    return Product.fromJson(json!);
  }

  /// `GET /promotions` — só as ativas, a do banner primeiro (022-A).
  Future<List<Promotion>> promotions() async {
    final json = await _api.get('/promotions');
    return _items(json).map(Promotion.fromJson).toList();
  }

  /// `GET /promotions/{id}/products` (022-A) — os cafés da promoção.
  Future<List<Product>> promotionProducts(String promotionId) async =>
      _items(await _api.get('/promotions/$promotionId/products')).map(Product.fromJson).toList();

  /// `GET /products/{id}/reviews` — avaliações só de leitura (006 US2), 5 por vez.
  Future<ReviewPage> reviews(String productId, {int offset = 0, int limit = 5}) async {
    final json = await _api.get('/products/$productId/reviews', query: {'limit': '$limit', 'offset': '$offset'});
    return ReviewPage.fromJson(json!);
  }

  /// `GET /me/recommendation` — indicação do dia, ou `null` (`204`: nada a indicar).
  Future<Recommendation?> recommendation() async {
    final json = await _api.get('/me/recommendation');
    return json == null ? null : Recommendation.fromJson(json);
  }

  /// `GET /catalog/products` — busca (2 a 50 caracteres) e catálogo, 20 por vez (031).
  Future<ProductPage> page({String? query, String? categoryId, int offset = 0}) async {
    final json = await _api.get('/catalog/products', query: {
      if (query != null && query.trim().isNotEmpty) 'q': query.trim(),
      if (categoryId != null) 'categoryId': categoryId,
      if (offset > 0) 'offset': '$offset',
    });
    return ProductPage.fromJson(json!);
  }

  /// `GET /catalog/popular` — os mais pedidos da loja (busca vazia sem histórico).
  Future<List<Product>> popular() async => _items(await _api.get('/catalog/popular')).map(Product.fromJson).toList();
}

/// Favoritos na conta (006 US3).
class FavoritesRepository {
  FavoritesRepository({required ApiClient api}) : _api = api;

  final ApiClient _api;

  /// `GET /me/favorites` — do mais recente ao mais antigo.
  Future<List<Product>> list() async => _items(await _api.get('/me/favorites')).map(Product.fromJson).toList();

  /// `PUT /me/favorites/{id}` (idempotente).
  Future<void> add(String productId) => _api.put('/me/favorites/$productId');

  /// `DELETE /me/favorites/{id}` (idempotente).
  Future<void> remove(String productId) => _api.delete('/me/favorites/$productId');
}

class OrderRepository {
  OrderRepository({required ApiClient api}) : _api = api;

  final ApiClient _api;

  /// `POST /orders/quote` — calcula valores sem criar o pedido.
  Future<PriceSummary> quote({
    required DeliveryType deliveryType,
    required List<CartItem> items,
  }) async {
    final json = await _api.post('/orders/quote', {
      'deliveryType': deliveryType.apiValue,
      'items': items.map((i) => i.toOrderJson()).toList(),
    });
    return PriceSummary.fromJson(json!);
  }

  /// `POST /orders` — cria o pedido.
  ///
  /// [idempotencyKey] é gerada por quem chama ([newIdempotencyKey]) uma vez por tentativa
  /// de compra e **reutilizada** em toda repetição: se a resposta se perder, repetir com a
  /// mesma chave devolve o mesmo pedido em vez de criar outro (research R11 L1 da 001).
  Future<Order> place({
    required DeliveryType deliveryType,
    required List<CartItem> items,
    required PaymentMethod paymentMethod,
    required String idempotencyKey,
    Address? address,
  }) async {
    final json = await _api.post(
      '/orders',
      {
        'deliveryType': deliveryType.apiValue,
        'paymentMethod': paymentMethod.apiValue,
        if (address != null) 'address': {'title': address.title, 'line': address.line},
        'items': items.map((i) => i.toOrderJson()).toList(),
      },
      {'Idempotency-Key': idempotencyKey},
    );
    return Order.fromJson(json!);
  }

  /// `POST /orders` 1.3.0 — o pedido é o carrinho da conta (007). Cartão: cartão salvo + CVV, com
  /// tempo limite de 20 s (research R12); ao repetir, a **mesma** [idempotencyKey].
  /// [expectedTotal] é o total que o cliente viu: se mudou, `409 total_changed`.
  Future<Order> checkout({
    required DeliveryType deliveryType,
    required PaymentMethod paymentMethod,
    required String idempotencyKey,
    Address? address,
    String? savedCardId,
    String? cvv,
    double? expectedTotal,
  }) async {
    final isCard = paymentMethod != PaymentMethod.pix;
    final json = await _api.post(
      '/orders',
      {
        'deliveryType': deliveryType.apiValue,
        'paymentMethod': paymentMethod.apiValue,
        if (address != null) 'address': {'title': address.title, 'line': address.line},
        if (isCard && savedCardId != null) 'card': {'savedCardId': savedCardId, 'cvv': cvv ?? ''},
        if (expectedTotal != null) 'expectedTotal': expectedTotal,
      },
      {'Idempotency-Key': idempotencyKey},
      isCard ? cardTimeout : null,
    );
    return Order.fromJson(json!);
  }

  /// Tempo limite do envio com cartão (o banco tem até 15 s no servidor).
  static const cardTimeout = Duration(seconds: 20);

  /// `GET /orders/{id}` — só consulta; nunca muda o pedido.
  Future<Order> order(String id) async {
    final json = await _api.get('/orders/$id');
    return Order.fromJson(json!);
  }

  /// `GET /orders/{id}/cancellation` (017) — prévia; nada é gravado.
  Future<CancellationQuote> cancellationQuote(String id) async =>
      CancellationQuote.fromJson((await _api.get('/orders/$id/cancellation'))!);

  /// `POST /orders/{id}/cancel` (017) — repetir devolve o mesmo.
  Future<Order> cancel(String id) async => Order.fromJson((await _api.post('/orders/$id/cancel'))!);

  /// `POST /orders/{id}/refund` (017) — a **mesma** [idempotencyKey] ao repetir.
  Future<Order> requestRefund(String id, {required String idempotencyKey}) async =>
      Order.fromJson((await _api.post('/orders/$id/refund', null, {'Idempotency-Key': idempotencyKey}))!);

  /// `POST /orders/{id}/received` (016) — "Recebi meu café" (idempotente).
  Future<Order> confirmReceived(String id) async => Order.fromJson((await _api.post('/orders/$id/received'))!);

  /// `POST /orders/{id}/door-seen` (016) — a animação da porta já tocou.
  Future<void> markDoorSeen(String id) => _api.post('/orders/$id/door-seen');

  /// `GET /orders/{id}/pix` (015) — só consulta a cobrança Pix do pedido.
  Future<PixCharge> pix(String orderId) async => PixCharge.fromJson((await _api.get('/orders/$orderId/pix'))!);

  /// `POST /orders/{id}/pix/renew` — "Gerar novo Pix": código e prazo novos, mesmo pedido.
  Future<PixCharge> renewPix(String orderId) async =>
      PixCharge.fromJson((await _api.post('/orders/$orderId/pix/renew'))!);

  /// `POST /orders/{id}/pix/cancel` — desiste do Pix (repetir devolve o mesmo estado).
  Future<PixCharge> cancelPix(String orderId) async =>
      PixCharge.fromJson((await _api.post('/orders/$orderId/pix/cancel'))!);

  /// Chave aleatória de 24 bytes em base64url (32 caracteres), sem pacote extra.
  static String newIdempotencyKey() {
    final bytes = List<int>.generate(24, (_) => _random.nextInt(256));
    return base64Url.encode(bytes).replaceAll('=', '');
  }

  static final _random = Random.secure();
}

/// Carrinho guardado na conta (007 D-A). O app nunca calcula preço: mostra a última resposta.
class CartRepository {
  CartRepository({required ApiClient api}) : _api = api;

  final ApiClient _api;

  /// `GET /me/cart?deliveryType=`
  Future<Cart> get({DeliveryType deliveryType = DeliveryType.deliver}) async =>
      Cart.fromJson((await _api.get('/me/cart', query: {'deliveryType': deliveryType.apiValue}))!);

  /// `POST /me/cart/items` — o mesmo café, tamanho e personalização (023) soma na mesma linha.
  Future<Cart> add(String productId, {String size = 'M', int quantity = 1, Customization? customization}) async =>
      Cart.fromJson((await _api.post('/me/cart/items', {
        'productId': productId,
        'size': size,
        'quantity': quantity,
        if (customization != null) 'customization': customization.toJson(),
      }))!);

  /// `PUT /me/cart/items/{lineId}` (023) — edita tamanho, quantidade e personalização; se ficar
  /// igual a outra linha, o servidor junta as duas.
  Future<Cart> edit(String lineId, {required String size, required int quantity, required Customization customization}) async =>
      Cart.fromJson((await _api.put('/me/cart/items/$lineId', {
        'size': size,
        'quantity': quantity,
        'customization': customization.toJson(),
      }))!);

  /// `PATCH /me/cart/items/{lineId}` — quantidade de 1 a 20.
  Future<Cart> update(String lineId, int quantity) async =>
      Cart.fromJson((await _api.patch('/me/cart/items/$lineId', {'quantity': quantity}))!);

  /// `DELETE /me/cart/items/{lineId}` (idempotente).
  Future<Cart> remove(String lineId) async => Cart.fromJson((await _api.delete('/me/cart/items/$lineId'))!);
}

/// Carteira de cupons e cupom do carrinho (022-A).
class CouponRepository {
  CouponRepository({required ApiClient api}) : _api = api;

  final ApiClient _api;

  /// `GET /me/coupons` — disponíveis e reservados, os que vencem antes primeiro.
  Future<List<AccountCoupon>> wallet() async =>
      _items(await _api.get('/me/coupons')).map(AccountCoupon.fromJson).toList();

  /// "Meus cupons" (022-B): disponíveis e o histórico (usados e vencidos, 90 dias).
  Future<({List<AccountCoupon> available, List<CouponHistoryItem> history})> mine() async {
    final json = await _api.get('/me/coupons');
    return (
      available: _items(json).map(AccountCoupon.fromJson).toList(),
      history: ((json?['history'] as List?) ?? const []).cast<Json>().map(CouponHistoryItem.fromJson).toList(),
    );
  }

  /// `PUT /me/coupons/{code}` — salva o cupom de uma promoção (idempotente).
  Future<AccountCoupon> save(String code) async =>
      AccountCoupon.fromJson((await _api.put('/me/coupons/${Uri.encodeComponent(code)}'))!);

  /// `PUT /me/cart/coupon` — aplica (ou troca) o cupom do carrinho.
  Future<Cart> apply(String code, {DeliveryType deliveryType = DeliveryType.deliver}) async => Cart.fromJson(
      (await _api.put('/me/cart/coupon', {'code': code}, {'deliveryType': deliveryType.apiValue}))!);

  /// `DELETE /me/cart/coupon` (idempotente).
  Future<Cart> remove({DeliveryType deliveryType = DeliveryType.deliver}) async =>
      Cart.fromJson((await _api.delete('/me/cart/coupon', query: {'deliveryType': deliveryType.apiValue}))!);
}

/// Cartões salvos (007 D-B: só a lista; cadastrar é a 011-A).
class CardRepository {
  CardRepository({required ApiClient api}) : _api = api;

  final ApiClient _api;

  /// `GET /me/cards` — até 5, sem número completo nem CVV.
  Future<List<SavedCard>> list() async => _items(await _api.get('/me/cards')).map(SavedCard.fromJson).toList();

  /// `POST /me/cards` (011-A) — devolve só o mascarado; o rascunho não é guardado.
  Future<SavedCard> create(CardDraft draft) async => SavedCard.fromJson((await _api.post('/me/cards', draft.toJson()))!);

  /// `DELETE /me/cards/{id}` (011-B) — pedidos antigos continuam com os 4 últimos dígitos.
  Future<void> remove(String id) => _api.delete('/me/cards/$id');
}

List<Json> _items(Json? json) => ((json?['items'] as List?) ?? const []).cast<Json>();

/// Mapa da entrega (008): só consulta; o servidor calcula trajeto, distância e entregador.
class MapRepository {
  MapRepository({required ApiClient api}) : _api = api;

  final ApiClient _api;

  /// `GET /orders/{id}/map`.
  Future<DeliveryMap> orderMap(String orderId) async => DeliveryMap.fromJson((await _api.get('/orders/$orderId/map'))!);
}

/// Arquivo baixado do servidor (018): bytes, tipo e o nome que o servidor deu
/// (`Content-Disposition`). O app nunca monta o nome a partir de texto do cliente.
class DownloadedFile {
  const DownloadedFile({required this.bytes, required this.contentType, required this.fileName});

  final List<int> bytes;
  final String contentType;
  final String fileName;

  /// Lê o `filename="..."` do cabeçalho; sem ele, usa [fallback]. Tira barras e caracteres de
  /// controle, para o nome nunca virar caminho.
  static String fileNameFrom(String? disposition, String fallback) {
    final match = RegExp(r'filename="?([^";]+)"?').firstMatch(disposition ?? '');
    final raw = match?.group(1)?.trim() ?? '';
    final safe = raw.replaceAll(RegExp(r'[\/\x00-\x1F\x7F]'), '').replaceAll('..', '');
    return safe.isEmpty ? fallback : safe;
  }
}

/// Comprovante e NFC-e simulada (018). Só o dono do pedido baixa; o conteúdo vem pronto do
/// servidor.
/// O que a exclusão da conta apaga e guarda (021-B).
class AccountDeletionPreview {
  const AccountDeletionPreview({
    required this.deletes,
    required this.keeps,
    required this.orderInProgress,
    required this.refundAvailable,
    required this.confirmWithPassword,
  });

  factory AccountDeletionPreview.fromJson(Json json) => AccountDeletionPreview(
        deletes: (json['deletes'] as List).cast<String>(),
        keeps: (json['keeps'] as List).cast<String>(),
        orderInProgress: json['orderInProgress'] as bool,
        refundAvailable: json['refundAvailable'] as num?,
        confirmWithPassword: json['confirmWith'] == 'password',
      );

  final List<String> deletes;
  final List<String> keeps;
  final bool orderInProgress;
  final num? refundAvailable;

  /// `false`: conta Google/Apple, confirma digitando "EXCLUIR".
  final bool confirmWithPassword;
}

/// Baixar meus dados e excluir a conta (021-B, contrato 1.5.0).
class PrivacyRepository {
  PrivacyRepository({required ApiClient api}) : _api = api;
  final ApiClient _api;

  /// `POST /me/data-export`: um JSON formatado ("meus-dados-AAAA-MM-DD.json").
  /// [password] em conta com senha; sem senha, a autorização simulada do provedor.
  Future<DownloadedFile> export({String? password}) async {
    final json = (await _api.post('/me/data-export', password != null ? {'password': password} : {'grant': 'simulado'}))!;
    final day = ((json['geradoEm'] as String?) ?? DateTime.now().toUtc().toIso8601String()).substring(0, 10);
    return DownloadedFile(
      bytes: utf8.encode(const JsonEncoder.withIndent('  ').convert(json)),
      contentType: 'application/json',
      fileName: 'meus-dados-$day.json',
    );
  }

  /// `GET /me/deletion`.
  Future<AccountDeletionPreview> preview() async => AccountDeletionPreview.fromJson((await _api.get('/me/deletion'))!);

  /// `POST /me/delete`: senha ou a palavra "EXCLUIR".
  Future<void> delete({String? password, String? word, bool acceptRefundLoss = false}) => _api.post('/me/delete', {
        if (password != null) 'password': password,
        if (word != null) 'word': word,
        'acceptRefundLoss': acceptRefundLoss,
      });
}

class DocumentRepository {
  DocumentRepository({required ApiClient api}) : _api = api;

  final ApiClient _api;

  /// `GET /orders/{id}/invoice` — situação da nota.
  Future<Invoice> invoice(String orderId) async => Invoice.fromJson((await _api.get('/orders/$orderId/invoice'))!);

  /// `GET /orders/{id}/receipt` — comprovante em PDF.
  Future<DownloadedFile> receipt(String orderId) =>
      _download('/orders/$orderId/receipt', 'comprovante-$orderId.pdf', 'application/pdf');

  /// `GET /orders/{id}/invoice/pdf` — DANFE NFC-e (demonstração).
  Future<DownloadedFile> invoicePdf(String orderId) =>
      _download('/orders/$orderId/invoice/pdf', 'nfce-$orderId.pdf', 'application/pdf');

  /// `GET /orders/{id}/invoice/xml` — XML da NFC-e (demonstração).
  Future<DownloadedFile> invoiceXml(String orderId) =>
      _download('/orders/$orderId/invoice/xml', 'nfce-$orderId.xml', 'application/xml');

  Future<DownloadedFile> _download(String path, String fallbackName, String fallbackType) async {
    final ApiResponse response;
    try {
      response = await _api.send(ApiRequest(method: HttpMethod.get, path: path));
    } on TimeoutException {
      throw ApiException.timeout;
    }
    if (!response.isSuccess) throw ApiException.fromResponse(response);
    final bytes = response.bytes;
    if (bytes == null || bytes.isEmpty) {
      throw const ApiException(statusCode: 0, code: 'unknown_error', message: 'Arquivo vazio.');
    }
    return DownloadedFile(
      bytes: bytes,
      contentType: (response.headers['content-type'] ?? fallbackType).split(';').first.trim(),
      fileName: DownloadedFile.fileNameFrom(response.headers['content-disposition'], fallbackName),
    );
  }
}

/// Avaliações (019): só quem recebeu o café avalia; repetir edita.
class ReviewRepository {
  ReviewRepository({required ApiClient api}) : _api = api;

  final ApiClient _api;

  /// `PUT /me/reviews/products/{productId}`.
  Future<MyReview> saveProductReview(String productId, {required int rating, String? comment}) async =>
      MyReview.fromJson((await _api.put('/me/reviews/products/$productId', _body(rating, comment)))!);

  /// `PUT /orders/{id}/rating` — a experiência do pedido.
  Future<MyReview> saveOrderRating(String orderId, {required int rating, String? comment}) async =>
      MyReview.fromJson((await _api.put('/orders/$orderId/rating', _body(rating, comment)))!);

  static Json _body(int rating, String? comment) {
    final text = comment?.trim();
    return {'rating': rating, 'comment': (text == null || text.isEmpty) ? null : text};
  }
}

/// Notificações da conta (020): lista, contador, lida e todas lidas.
/// Resposta do contador: não lidas e, só na demonstração, a inter tela que o ADM mandou mostrar
/// (`no_internet`, `server_down`, `unexpected_error`, `product_unavailable`, `order_not_found` ou
/// `not_found`).
class UnreadSummary {
  const UnreadSummary({required this.count, this.demoInterScreen});
  final int count;
  final String? demoInterScreen;
}

class NotificationRepository {
  NotificationRepository({required ApiClient api}) : _api = api;

  final ApiClient _api;

  /// `GET /me/notifications?cursor=` — mais nova primeiro.
  Future<NotificationPage> page({String? cursor}) async => NotificationPage.fromJson(
      (await _api.get('/me/notifications', query: {if (cursor != null) 'cursor': cursor}))!);

  /// `GET /me/notifications/unread-count`.
  Future<int> unreadCount() async => (await unreadSummary()).count;

  /// O mesmo, com a inter tela forçada pelo ADM, quando houver (024, `demoInterScreen`).
  Future<UnreadSummary> unreadSummary() async {
    final json = (await _api.get('/me/notifications/unread-count'))!;
    final forced = json['demoInterScreen'];
    return UnreadSummary(
      count: (json['count'] as num).toInt(),
      demoInterScreen: forced is Map ? forced['screen'] as String? : null,
    );
  }

  /// As que chegaram depois de [lastId] (para o aviso curto), da mais nova para a mais antiga.
  /// Sem [lastId], a primeira página inteira.
  Future<List<AppNotification>> since(String? lastId) async {
    final items = (await page()).items;
    if (lastId == null) return items;
    final i = items.indexWhere((n) => n.id == lastId);
    return i < 0 ? items : items.sublist(0, i);
  }

  /// `POST /me/notifications/{id}/read` (idempotente).
  Future<void> markRead(String id) => _api.post('/me/notifications/$id/read');

  /// `POST /me/notifications/read-all`.
  Future<void> markAllRead() => _api.post('/me/notifications/read-all');
}

/// Perfil (010, contrato 1.5.0): editar nome e usuário, trocar e-mail e senha, histórico.
class ProfileRepository {
  ProfileRepository({required ApiClient api}) : _api = api;

  final ApiClient _api;

  /// `PATCH /me` — só os campos informados.
  Future<User> update({String? name, String? username}) async => User.fromJson((await _api.patch('/me', {
        if (name != null) 'name': name,
        if (username != null) 'username': username,
      }))!);

  /// `PUT /me/email` — [password] quando a conta tem senha.
  Future<User> changeEmail({required String email, String? password}) async =>
      User.fromJson((await _api.put('/me/email', {'email': email, if (password != null) 'password': password}))!);

  /// `PUT /me/password` — [currentPassword] quando a conta tem senha; encerra as outras sessões.
  Future<void> changePassword({String? currentPassword, required String newPassword}) =>
      _api.put('/me/password', {if (currentPassword != null) 'currentPassword': currentPassword, 'newPassword': newPassword});

  /// `GET /me/orders?cursor=` — mais novo primeiro, 10 por vez.
  Future<OrderHistoryPage> history({String? cursor}) async =>
      OrderHistoryPage.fromJson((await _api.get('/me/orders', query: {if (cursor != null) 'cursor': cursor}))!);
}

/// Painel de ADM, base (024, contrato 1.6.0): índices, pedidos, registro e a aba Demonstração.
/// O papel é conferido pelo servidor a cada chamada: `403 forbidden` aqui quer dizer que a conta
/// perdeu o papel de ADM (o app volta ao login).
class AdminRepository {
  AdminRepository({required ApiClient api}) : _api = api;

  final ApiClient _api;

  /// Entra como a conta ADM de demonstração sobre o mesmo [inner] (testes e simulador: as
  /// operações `/demo/*` passaram a exigir o papel ADM, 024 FR-013).
  static Future<AdminRepository> signInDemo(ApiClient inner,
      {String identifier = 'admin', String password = '123456'}) async {
    final store = InMemorySessionStore();
    final api = AuthorizedApiClient(inner: inner, sessionStore: store);
    await AuthRepository(api: api, sessionStore: store).login(identifier: identifier, password: password);
    return AdminRepository(api: api);
  }

  /// `POST /demo/inter-screens`: a inter tela [screen] aparece para todas as contas de cliente e
  /// entregador (nunca para ADM), na próxima consulta do contador de notificações.
  Future<void> forceInterScreen(String screen) => _api.post('/demo/inter-screens', {'screen': screen});

  /// `GET /admin/dashboard`.
  Future<AdminDashboard> dashboard() async => AdminDashboard.fromJson((await _api.get('/admin/dashboard'))!);

  /// `GET /admin/orders` — 20 por vez.
  Future<AdminPage<AdminOrderSummary>> orders({
    AdminOrderFilter filter = AdminOrderFilter.today,
    OrderStatus? status,
    String? cursor,
  }) async {
    final json = (await _api.get('/admin/orders', query: {
      'filter': filter.apiValue,
      if (status != null) 'status': status.apiValue,
      if (cursor != null) 'cursor': cursor,
    }))!;
    return AdminPage(
      items: [for (final o in (json['items'] as List).cast<Json>()) AdminOrderSummary.fromJson(o)],
      nextCursor: json['nextCursor'] as String?,
    );
  }

  /// `GET /admin/orders/{id}` — só leitura.
  Future<AdminOrder> order(String id) async => AdminOrder.fromJson((await _api.get('/admin/orders/$id'))!);

  /// `POST /admin/orders/{id}/courier` (028): designar ou redesignar o entregador.
  Future<AdminOrder> assignCourier(String id, String courierId) async =>
      AdminOrder.fromJson((await _api.post('/admin/orders/$id/courier', {'courierId': courierId}))!);

  /// `GET /admin/audit` — mais novo primeiro, 20 por vez.
  Future<AdminPage<AuditEntry>> audit({DateTime? from, DateTime? to, String? adminId, String? type, String? cursor}) async {
    final json = (await _api.get('/admin/audit', query: {
      if (from != null) 'from': from.toUtc().toIso8601String(),
      if (to != null) 'to': to.toUtc().toIso8601String(),
      if (adminId != null) 'adminId': adminId,
      if (type != null) 'type': type,
      if (cursor != null) 'cursor': cursor,
    }))!;
    return AdminPage(
      items: [for (final a in (json['items'] as List).cast<Json>()) AuditEntry.fromJson(a)],
      nextCursor: json['nextCursor'] as String?,
    );
  }

  /// `GET /admin/demo` — a aba Demonstração aparece só com `enabled`.
  Future<AdminDemoInfo> demoInfo() async => AdminDemoInfo.fromJson((await _api.get('/admin/demo'))!);

  // ---------------------------------------------------------- aba Demonstração (FR-013)

  /// `POST /demo/orders/{id}/advance`.
  Future<Order> advance(String orderId) async => Order.fromJson((await _api.post('/demo/orders/$orderId/advance'))!);

  /// `POST /demo/orders/{id}/pix/settle` — o banco do Pix responde agora (resultado sorteado).
  Future<void> settlePix(String orderId) => _api.post('/demo/orders/$orderId/pix/settle');

  /// `POST /demo/pix/{id}/expiring` — o aviso de 2 minutos agora. `true` se o aviso foi criado.
  Future<bool> pixExpiring(String orderId) async =>
      (await _api.post('/demo/pix/$orderId/expiring'))?['notified'] == true;

  /// `POST /demo/orders/{id}/courier` — marcação do entregador: `delivered`, `absent` ou `refused`.
  Future<Order> courierMark(String orderId, String mark) async =>
      Order.fromJson((await _api.post('/demo/orders/$orderId/courier', {'mark': mark}))!);

  /// `POST /demo/orders/{id}/review` — decisão da análise: `retry`, `cancel`, `cancel_full_refund`, `close`.
  Future<void> reviewDecision(String orderId, String decision) =>
      _api.post('/demo/orders/$orderId/review', {'decision': decision});

  /// `POST /demo/orders/{id}/cancellation/settle` — o banco confirma o cancelamento agora.
  Future<void> settleCancellation(String orderId) => _api.post('/demo/orders/$orderId/cancellation/settle');

  /// `POST /demo/deliveries/sweep` — aplica os prazos da entrega agora. Devolve quantos mudaram.
  Future<int> sweepDeliveries() async => ((await _api.post('/demo/deliveries/sweep'))?['closed'] as num?)?.toInt() ?? 0;

  /// `POST /demo/legal/{type}/publish` — nova versão dos termos (`terms`, `privacy`...).
  Future<void> publishLegal(String type, String changesSummary) =>
      _api.post('/demo/legal/$type/publish', {'changesSummary': changesSummary});

  /// `POST /demo/reset` — restaura os dados de demonstração (a sessão do ADM também acaba).
  Future<void> resetDemo() => _api.post('/demo/reset');
}
