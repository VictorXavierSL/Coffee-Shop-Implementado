import 'dart:convert';

import '../models/models.dart';
import 'api_client.dart';
import 'mock_accounts.dart';
import 'mock_admin.dart';
import 'mock_catalog.dart';
import 'mock_database.dart';
import 'mock_validation.dart';

/// Simulador em memória que implementa o protocolo [ApiClient] — **só para testes**.
///
/// Responde como o contrato 1.4.0 (`packages/api_contract/openapi.yaml`): mesmos caminhos,
/// códigos HTTP e corpos JSON. Cada resposta passa por `jsonEncode`/`jsonDecode` para
/// simular a serialização da rede. Os testes de contrato (`test/contract/`) rodam a mesma
/// bateria contra ele e contra o servidor real da 002.
///
/// Diferenças do servidor real: não envia `X-Contract-Version`, guarda tudo em memória e
/// usa um hash de teste em vez de bcrypt.
class MockApiClient implements ApiClient {
  MockApiClient({
    MockDatabase? database,
    this.latency = const Duration(milliseconds: 450),
    this.demoMode = false,
    this.demoKey,
  }) : _db = database ?? MockDatabase();

  final MockDatabase _db;
  final Duration latency;

  /// `DEMO_MODE` do servidor: libera o avanço de demonstração e o `POST /demo/reset`
  /// (este só com a chave certa). Desligado → `403 demo_disabled`.
  final bool demoMode;

  /// `DEMO_RESET_KEY` do servidor.
  final String? demoKey;

  static const contractVersion = '1.6.0';

  MockDatabase get database => _db;
  MockAccounts get _accounts => _db.accounts;
  MockCatalog get _catalog => _db.catalog;

  bool _keyOk(String? key) {
    final expected = demoKey;
    return demoMode && expected != null && key != null && _constantTimeEquals(key, expected);
  }

  @override
  Future<ApiResponse> send(ApiRequest request) async {
    if (latency > Duration.zero) await Future<void>.delayed(latency);
    final response = _route(request);
    _db.monitoring.onResponse(response); // 027: erros por código
    final body = response.body == null ? null : jsonDecode(jsonEncode(response.body)) as Json;
    return ApiResponse(response.statusCode, body, response.headers, response.bytes);
  }

  ApiResponse _route(ApiRequest r) {
    var path = r.path.split('?').first;
    if (path == '/v1' || path.startsWith('/v1/')) path = path.substring(3);
    final segments = path.split('/').where((s) => s.isNotEmpty).toList();
    final headers = {for (final e in r.headers.entries) e.key.toLowerCase(): e.value};
    final body = r.body ?? const <String, dynamic>{};
    final m = r.method;

    // Rotas públicas
    switch ((m, segments)) {
      case (HttpMethod.get, ['health']):
        return ApiResponse(200, {
          'status': 'ok',
          'database': 'ok',
          'contractVersion': contractVersion,
          'serverVersion': 'simulador',
          'time': _db.now().toUtc().toIso8601String(),
        });
      case (HttpMethod.post, ['auth', 'login']):
        return _accounts.login(body);
      case (HttpMethod.post, ['auth', 'register']):
        return _accounts.register(body);
      case (HttpMethod.post, ['auth', 'external']):
        return _accounts.external(body);
      case (HttpMethod.post, ['auth', 'remembered']):
        return _accounts.remembered(body, headers);
      case (HttpMethod.post, ['auth', 'resume']):
        return _accounts.resume(body, headers);
      case (HttpMethod.post, ['auth', 'password', 'forgot']):
        return _accounts.forgot(body);
      case (HttpMethod.post, ['auth', 'password', 'reset']):
        return _accounts.resetPassword(body);
      case (HttpMethod.post, ['demo', 'reset']):
        return _reset(headers['x-demo-key'], headers['authorization']);
      case (HttpMethod.get, ['demo', 'inbox']):
        return _accounts.demoInbox(demoMode, r.query);
      case (HttpMethod.post, ['demo', 'legal', final type, 'publish']):
        return _accounts.publishLegal(
            _keyOk(headers['x-demo-key']) || _demoAdmin(headers['authorization']) != null, type, body,
            adminId: _keyOk(headers['x-demo-key']) ? null : _demoAdmin(headers['authorization']));
      case (HttpMethod.get, ['legal']):
        return _accounts.legalVersions();
      case (HttpMethod.get, ['legal', final type]):
        return _accounts.legalDocument(type);
      case (HttpMethod.get, ['avatars', final id]):
        return _accounts.avatar(id);
      case (HttpMethod.get, ['product-images', final id]):
        return _db.operation.image(id);
    }

    if (!_knownPath(segments)) {
      return _error(404, 'not_found', 'Rota não encontrada.');
    }

    // Rotas autenticadas
    final token = _bearer(headers['authorization']);
    final userId = token == null ? null : _db.userForToken(token);
    if (userId == null) {
      return _error(401, 'unauthorized', 'Sessão expirada. Faça login novamente.');
    }

    // 030: conta em análise ou bloqueada recebe o 403 em toda chamada.
    if (_accounts.accountState(userId) case final refused?) return refused;

    // Barreira do aceite dos termos (021-A R2).
    final gate = _accounts.termsGate(userId, m, segments);
    if (gate != null) return gate;

    // 015: o simulador não tem tarefa de fundo; o que o PixSettler faria a cada segundo vem aqui.
    _db.cart.tickPix();

    // 028: Painel do entregador. O papel é conferido a cada chamada, com a mesma recusa do ADM.
    if (segments.first == 'courier') {
      if (_db.admin.roleOf(userId) != 'entregador') return _db.admin.deny(userId, m.name.toUpperCase(), '/v1$path');
      final c = _db.couriers;
      return switch ((m, segments)) {
        (HttpMethod.get, ['courier', 'available']) => c.available(),
        (HttpMethod.get, ['courier', 'deliveries']) => c.deliveries(userId),
        (HttpMethod.get, ['courier', 'history']) => c.history(userId, r.query),
        (HttpMethod.post, ['courier', 'position']) => c.position(userId, body),
        (HttpMethod.post, ['courier', 'trip', 'start']) => c.startTrip(userId),
        (HttpMethod.post, ['courier', 'deliveries', final id, 'take']) => c.take(userId, id),
        (HttpMethod.post, ['courier', 'deliveries', final id, 'return']) => c.giveBack(userId, id),
        (HttpMethod.post, ['courier', 'deliveries', final id, 'marks']) => c.mark(userId, id, body),
        (HttpMethod.get, ['courier', 'deliveries', final id, 'chat']) => _db.chat.thread(userId, id, r.query, role: 'courier'),
        (HttpMethod.post, ['courier', 'deliveries', final id, 'chat', 'messages']) => _db.chat.send(userId, id, body, role: 'courier'),
        _ => _error(405, 'method_not_allowed', 'Método não permitido nesta rota.'),
      };
    }

    // 024: Painel de ADM. O papel é conferido a cada chamada; a recusa é genérica e registrada.
    if (segments.first == 'admin') {
      if (!_db.admin.isAdmin(userId)) return _db.admin.deny(userId, m.name.toUpperCase(), '/v1$path');
      return switch ((m, segments)) {
        (HttpMethod.get, ['admin', 'dashboard']) => _db.admin.dashboard(),
        (HttpMethod.get, ['admin', 'orders']) => _db.admin.orders(r.query),
        (HttpMethod.get, ['admin', 'orders', final id]) => _db.admin.order(id),
        (HttpMethod.post, ['admin', 'orders', final id, 'courier']) => _db.couriers.assign(userId, id, body), // 028
        (HttpMethod.get, ['admin', 'chats']) => _db.chat.adminList(r.query), // 029
        (HttpMethod.get, ['admin', 'chats', final id]) => _db.chat.adminThread(userId, id),
        (HttpMethod.get, ['admin', 'audit']) => _db.admin.auditPage(r.query),
        (HttpMethod.get, ['admin', 'demo']) => _db.admin.demo(demoMode: demoMode),
        // 025: operação.
        (HttpMethod.get, ['admin', 'products']) => _db.operation.products(r.query),
        (HttpMethod.post, ['admin', 'products']) => _db.operation.createProduct(userId, body),
        (HttpMethod.get, ['admin', 'products', final id]) => _db.operation.product(id),
        (HttpMethod.put, ['admin', 'products', final id]) => _db.operation.updateProduct(userId, id, body),
        (HttpMethod.delete, ['admin', 'products', final id]) => _db.operation.deleteProduct(userId, id),
        (HttpMethod.put, ['admin', 'products', final id, 'image']) => _db.operation.uploadImage(userId, id, r.bytes),
        (HttpMethod.get, ['admin', 'beans']) => _db.operation.beans(),
        // 027: monitoramento.
        (HttpMethod.get, ['admin', 'dashboard', 'summary']) => _db.monitoring.summary(r.query),
        (HttpMethod.get, ['admin', 'dashboard', 'rankings']) => _db.monitoring.rankings(r.query),
        (HttpMethod.get, ['admin', 'dashboard', 'regions']) => _db.monitoring.regions(r.query),
        (HttpMethod.get, ['admin', 'status']) => _db.monitoring.status(r.query, contractVersion: contractVersion),
        // 026: pessoas e moderação (e a análise da 030).
        (HttpMethod.get, ['admin', 'users']) => _db.people.list(r.query),
        (HttpMethod.get, ['admin', 'users', final id]) => _db.people.get(id),
        (HttpMethod.post, ['admin', 'users', final id, 'password-reset']) => _db.people.passwordReset(userId, id),
        (HttpMethod.post, ['admin', 'users', final id, 'unlock']) => _db.people.unlock(userId, id),
        (HttpMethod.post, ['admin', 'users', final id, 'suspend']) => _db.people.suspend(userId, id, body, headers['x-admin-password']),
        (HttpMethod.post, ['admin', 'users', final id, 'reactivate']) => _db.people.reactivate(userId, id, headers['x-admin-password']),
        (HttpMethod.post, ['admin', 'users', final id, 'review']) => _db.people.startReview(userId, id, body, headers['x-admin-password']),
        (HttpMethod.post, ['admin', 'users', final id, 'review', 'end']) => _db.people.endReview(userId, id, headers['x-admin-password']),
        (HttpMethod.put, ['admin', 'users', final id, 'role']) => _db.people.setRole(userId, id, body, headers['x-admin-password']),
        (HttpMethod.get, ['admin', 'couriers']) => _db.people.list(r.query, onlyRole: 'entregador'),
        (HttpMethod.get, ['admin', 'couriers', final id]) => _db.people.courier(id),
        (HttpMethod.get, ['admin', 'ratings']) => _db.people.ratings(r.query),
        (HttpMethod.post, ['admin', 'ratings', final id, 'block']) => _db.people.block(userId, id, body),
        (HttpMethod.post, ['admin', 'ratings', final id, 'unblock']) => _db.people.unblock(userId, id),
        (HttpMethod.post, ['admin', 'ratings', final id, 'feature']) => _db.people.feature(userId, id),
        (HttpMethod.delete, ['admin', 'ratings', final id]) => _db.people.delete(userId, id),
        (HttpMethod.get, ['admin', 'categories']) => _db.operation.categories(),
        (HttpMethod.post, ['admin', 'categories']) => _db.operation.saveCategory(userId, body),
        (HttpMethod.put, ['admin', 'categories', final id]) => _db.operation.saveCategory(userId, body, id),
        (HttpMethod.get, ['admin', 'extras']) => _db.operation.extrasList(),
        (HttpMethod.post, ['admin', 'extras']) => _db.operation.saveExtra(userId, body),
        (HttpMethod.put, ['admin', 'extras', final id]) => _db.operation.saveExtra(userId, body, id),
        (HttpMethod.get, ['admin', 'promotions']) => _db.operation.promotions(),
        (HttpMethod.post, ['admin', 'promotions']) => _db.operation.savePromotion(userId, body),
        (HttpMethod.put, ['admin', 'promotions', final id]) => _db.operation.savePromotion(userId, body, id),
        (HttpMethod.get, ['admin', 'coupons']) => _db.operation.coupons(),
        (HttpMethod.post, ['admin', 'coupons']) => _db.operation.saveCoupon(userId, body),
        (HttpMethod.get, ['admin', 'coupons', final id]) => _db.operation.coupon(id),
        (HttpMethod.put, ['admin', 'coupons', final id]) => _db.operation.saveCoupon(userId, body, id),
        (HttpMethod.get, ['admin', 'fees']) => _db.operation.getFees(),
        (HttpMethod.put, ['admin', 'fees']) => _db.operation.updateFees(userId, body, headers['x-admin-password']),
        (HttpMethod.get, ['admin', 'reviews']) => _db.operation.reviewQueue(),
        (HttpMethod.get, ['admin', 'reviews', final id]) => _db.operation.reviewDetail(id),
        (HttpMethod.post, ['admin', 'reviews', final id, 'decision']) => _db.operation.decide(userId, id, body),
        _ => _error(405, 'method_not_allowed', 'Método não permitido nesta rota.'),
      };
    }

    // 024 FR-013: /demo/* só para ADM. A operação sobre um pedido age em nome do dono do pedido e,
    // se der certo, entra no registro como demo.<operação>.
    if (segments.first == 'demo') {
      if (!demoMode) return _error(403, 'demo_disabled', 'Operação de demonstração indisponível.');
      if (!_db.admin.isAdmin(userId)) return _db.admin.deny(userId, m.name.toUpperCase(), '/v1$path');
      String? orderId;
      var acting = userId;
      if (segments.length >= 3 && (segments[1] == 'orders' || segments[1] == 'pix')) {
        orderId = segments[2];
        final owner = _db.findOrder(orderId)?['userId'] as String?;
        if (owner == null) return _error(404, 'order_not_found', 'Pedido não encontrado.');
        acting = owner;
      }
      final response = _authed(r, m, segments, acting, token!, headers, body);
      if (response.statusCode < 400) {
        _db.admin.record(userId, 'demo.${MockAdmin.demoAction(segments)}', orderId == null ? 'system' : 'order',
            targetId: orderId);
      }
      return response;
    }

    return _authed(r, m, segments, userId, token!, headers, body);
  }

  ApiResponse _authed(ApiRequest r, HttpMethod m, List<String> segments, String userId, String? token,
      Map<String, String> headers, Json body) {
    return switch ((m, segments)) {
      (HttpMethod.post, ['auth', 'logout']) => _accounts.logout(token!),
      (HttpMethod.put, ['me', 'avatar']) => _accounts.uploadAvatar(userId, r.bytes),
      (HttpMethod.delete, ['me', 'avatar']) => _accounts.removeAvatar(userId),
      (HttpMethod.post, ['me', 'legal-acceptance']) => _accounts.accept(userId, body),
      (HttpMethod.get, ['cep', final cep]) => _accounts.cep(userId, cep),
      (HttpMethod.put, ['me', 'address']) => _accounts.saveAddress(userId, body),
      (HttpMethod.post, ['me', 'address', 'locate']) => _accounts.locate(userId, body),
      (HttpMethod.post, ['me', 'address', 'preview']) => _accounts.preview(userId, body),
      (HttpMethod.get, ['me']) => ApiResponse(200, _db.userJson(userId)),
      (HttpMethod.patch, ['me']) => _accounts.updateProfile(userId, body),
      (HttpMethod.put, ['me', 'email']) => _accounts.changeEmail(userId, body),
      (HttpMethod.put, ['me', 'password']) => _accounts.changePassword(userId, token!, body),
      (HttpMethod.get, ['me', 'orders']) => _db.orderHistory(userId, r.query),
      (HttpMethod.get, ['categories']) => ApiResponse(200, {'items': _db.categories}),
      (HttpMethod.get, ['products']) => _products(r.query),
      (HttpMethod.get, ['products', final id]) => _product(id, userId),
      (HttpMethod.get, ['products', final id, 'reviews']) => _catalog.reviewsPage(id, r.query),
      (HttpMethod.get, ['me', 'favorites']) => _catalog.favorites(userId),
      (HttpMethod.put, ['me', 'favorites', final id]) => _catalog.addFavorite(userId, id),
      (HttpMethod.delete, ['me', 'favorites', final id]) => _catalog.removeFavorite(userId, id),
      (HttpMethod.get, ['me', 'recommendation']) => _catalog.recommendation(userId),
      (HttpMethod.get, ['catalog', 'products']) => _catalog.search(r.query),
      (HttpMethod.get, ['catalog', 'popular']) => _catalog.popular(),
      (HttpMethod.get, ['promotions']) => _db.coupons.promotionsOf(userId),
      (HttpMethod.get, ['promotions', final id, 'products']) => _promotionProducts(id),
      (HttpMethod.get, ['me', 'coupons']) => _db.coupons.wallet(userId),
      (HttpMethod.put, ['me', 'coupons', final code]) => _db.coupons.save(userId, code),
      (HttpMethod.put, ['me', 'cart', 'coupon']) =>
        _db.coupons.apply(userId, body, r.query['deliveryType'] ?? 'deliver'),
      (HttpMethod.delete, ['me', 'cart', 'coupon']) => _db.coupons.remove(userId, r.query['deliveryType'] ?? 'deliver'),
      (HttpMethod.post, ['orders', 'quote']) => _quote(body, userId),
      (HttpMethod.get, ['me', 'cart']) => _db.cart.get(userId, r.query),
      (HttpMethod.post, ['me', 'cart', 'items']) => _db.cart.add(userId, body),
      (HttpMethod.put, ['me', 'cart', 'items', final id]) => _db.cart.edit(userId, id, body),
      (HttpMethod.patch, ['me', 'cart', 'items', final id]) => _db.cart.update(userId, id, body),
      (HttpMethod.delete, ['me', 'cart', 'items', final id]) => _db.cart.remove(userId, id),
      (HttpMethod.get, ['me', 'cards']) => _db.cart.cards(userId),
      (HttpMethod.post, ['me', 'cards']) => _db.cart.createCard(userId, body),
      (HttpMethod.delete, ['me', 'cards', final id]) => _db.cart.removeCard(userId, id),
      (HttpMethod.post, ['me', 'data-export']) => _db.privacy.export(userId, body),
      (HttpMethod.get, ['me', 'deletion']) => _db.privacy.preview(userId),
      (HttpMethod.post, ['me', 'delete']) => _db.privacy.delete(userId, body),
      (HttpMethod.post, ['orders']) => _createOrder(userId, body, headers['idempotency-key']),
      (HttpMethod.get, ['orders', final id]) => _getOrder(userId, id),
      (HttpMethod.get, ['orders', final id, 'map']) => _orderMap(userId, id),
      // 029: chat da entrega (cliente).
      (HttpMethod.get, ['orders', final id, 'chat']) => _db.chat.thread(userId, id, r.query, role: 'customer'),
      (HttpMethod.post, ['orders', final id, 'chat', 'messages']) => _db.chat.send(userId, id, body, role: 'customer'),
      (HttpMethod.get, ['orders', final id, 'receipt']) => _withOrder(userId, id, _db.documents.receipt),
      (HttpMethod.get, ['orders', final id, 'invoice']) => _withOrder(userId, id, _db.documents.invoice),
      (HttpMethod.get, ['orders', final id, 'invoice', final kind]) when kind == 'pdf' || kind == 'xml' => _withOrder(
          userId, id, (o) => _db.documents.invoiceFile(o, pdf: kind == 'pdf', customerName: '${_db.userJson(userId)['name']}')),
      (HttpMethod.get, ['orders', final id, 'cancellation']) => _withOrder(userId, id, _db.delivery.quote),
      (HttpMethod.post, ['orders', final id, 'cancel']) => _withOrder(userId, id, _db.delivery.cancelByCustomer),
      (HttpMethod.post, ['orders', final id, 'refund']) =>
        _withOrder(userId, id, (o) => _db.delivery.refund(o, headers['idempotency-key'])),
      (HttpMethod.post, ['demo', 'orders', final id, 'cancellation', 'settle']) =>
        _demo(() => _withOrder(userId, id, _db.delivery.settle)),
      (HttpMethod.post, ['orders', final id, 'received']) => _withOrder(userId, id, _db.delivery.received),
      (HttpMethod.put, ['orders', final id, 'rating']) => _withOrder(userId, id, (o) => _db.ratings.saveOrder(o, body)),
      (HttpMethod.put, ['me', 'reviews', 'products', final id]) => _db.ratings.saveProduct(userId, id, body),
      (HttpMethod.post, ['orders', final id, 'door-seen']) => _withOrder(userId, id, _db.delivery.doorSeen),
      (HttpMethod.post, ['demo', 'orders', final id, 'courier']) =>
        _demo(() => _withOrder(userId, id, (o) => _db.delivery.courier(o, body['mark']))),
      (HttpMethod.post, ['demo', 'orders', final id, 'review']) =>
        _demo(() => _withOrder(userId, id, (o) => _db.delivery.review(o, body['decision']))),
      (HttpMethod.post, ['demo', 'deliveries', 'sweep']) => _demo(() => _sweep(body)),
      (HttpMethod.post, ['demo', 'inter-screens']) => _db.notifications.forceInterScreen(body),
      (HttpMethod.get, ['orders', final id, 'pix']) => _db.cart.getPix(userId, id),
      (HttpMethod.post, ['orders', final id, 'pix', 'renew']) => _db.cart.renewPix(userId, id),
      (HttpMethod.post, ['orders', final id, 'pix', 'cancel']) => _db.cart.cancelPix(userId, id),
      (HttpMethod.post, ['demo', 'orders', final id, 'pix', 'settle']) =>
        _db.cart.settlePix(userId, id, demoMode: demoMode),
      (HttpMethod.post, ['demo', 'orders', final id, 'advance']) => _advance(userId, id),
      // 020: notificações.
      (HttpMethod.get, ['me', 'notifications']) => _db.notifications.list(userId, r.query),
      (HttpMethod.get, ['me', 'notifications', 'unread-count']) => _db.notifications.unreadCount(userId),
      (HttpMethod.post, ['me', 'notifications', 'read-all']) => _db.notifications.readAll(userId),
      (HttpMethod.post, ['me', 'notifications', final id, 'read']) => _db.notifications.read(userId, id),
      (HttpMethod.post, ['demo', 'pix', final id, 'expiring']) => _db.cart.expiringPix(userId, id, demoMode: demoMode),
      _ => _error(405, 'method_not_allowed', 'Método não permitido nesta rota.'),
    };
  }

  static bool _knownPath(List<String> s) => switch (s) {
        ['auth', 'logout'] || ['me'] || ['categories'] || ['products'] || ['promotions'] => true,
        ['products', _] || ['orders'] || ['orders', _] => true,
        ['demo', 'orders', _, 'advance'] || ['auth', 'login'] || ['health'] => true,
        ['demo', 'reset'] || ['demo', 'inbox'] || ['demo', 'legal', _, 'publish'] => true,
        ['auth', 'register'] || ['auth', 'external'] || ['auth', 'remembered'] || ['auth', 'resume'] => true,
        ['auth', 'password', 'forgot'] || ['auth', 'password', 'reset'] => true,
        ['me', 'avatar'] || ['me', 'legal-acceptance'] || ['me', 'address'] || ['me', 'address', 'locate' || 'preview'] || ['avatars', _] => true,
        ['legal'] || ['legal', _] || ['cep', _] => true,
        ['products', _, 'reviews'] || ['me', 'favorites'] || ['me', 'favorites', _] => true,
        ['me', 'recommendation'] || ['catalog', 'products'] || ['catalog', 'popular'] => true,
        ['me', 'cart'] || ['me', 'cart', 'items'] || ['me', 'cart', 'items', _] || ['me', 'cards'] => true,
        ['orders', _, 'map'] || ['orders', _, 'rating'] || ['me', 'reviews', 'products', _] => true,
        ['orders', _, 'chat'] || ['orders', _, 'chat', 'messages'] || ['admin', 'chats'] || ['admin', 'chats', _] => true, // 029
        ['courier', 'deliveries', _, 'chat'] || ['courier', 'deliveries', _, 'chat', 'messages'] => true,
        ['orders', _, 'received' || 'door-seen'] || ['demo', 'orders', _, 'courier' || 'review'] => true,
        ['demo', 'deliveries', 'sweep'] => true,
        ['demo', 'inter-screens'] => true,
        ['orders', _, 'receipt' || 'invoice'] || ['orders', _, 'invoice', 'pdf' || 'xml'] => true,
        ['orders', _, 'cancellation' || 'cancel' || 'refund'] || ['demo', 'orders', _, 'cancellation', 'settle'] => true,
        ['orders', _, 'pix'] || ['orders', _, 'pix', 'renew' || 'cancel'] => true,
        ['demo', 'orders', _, 'pix', 'settle'] => true,
        ['me', 'notifications'] || ['me', 'notifications', 'unread-count' || 'read-all'] => true,
        ['me', 'email' || 'password' || 'orders'] => true,
        ['me', 'cards', _] => true,
        ['me', 'data-export' || 'deletion' || 'delete'] => true,
        ['me', 'notifications', _, 'read'] || ['demo', 'pix', _, 'expiring'] => true,
        ['admin', 'dashboard' || 'orders' || 'audit' || 'demo'] || ['admin', 'orders', _] => true, // 024
        ['admin', 'beans'] => true,
        ['admin', 'status'] || ['admin', 'dashboard', 'summary' || 'rankings' || 'regions'] => true, // 027
        ['courier', 'available' || 'deliveries' || 'history' || 'position'] || ['courier', 'trip', 'start'] => true, // 028
        ['courier', 'deliveries', _, 'take' || 'return' || 'marks'] || ['admin', 'orders', _, 'courier'] => true,
        ['admin', 'users' || 'couriers' || 'ratings'] || ['admin', 'users' || 'couriers' || 'ratings', _] => true, // 026
        ['admin', 'users', _, 'password-reset' || 'unlock' || 'suspend' || 'reactivate' || 'review' || 'role'] => true,
        ['admin', 'users', _, 'review', 'end'] || ['admin', 'ratings', _, 'block' || 'unblock' || 'feature'] => true,
        ['admin', 'products' || 'categories' || 'extras' || 'promotions' || 'coupons' || 'fees' || 'reviews'] =>
          true, // 025
        ['admin', 'products' || 'categories' || 'extras' || 'promotions' || 'coupons' || 'reviews', _] => true,
        ['admin', 'reviews', _, 'decision'] || ['admin', 'products', _, 'image'] => true,
        ['promotions', _, 'products'] || ['me', 'coupons'] || ['me', 'coupons', _] || ['me', 'cart', 'coupon'] => true,
        _ => false,
      };

  // ---------------------------------------------------------------- auth

  static String? _bearer(String? header) {
    if (header == null || header.length > 200 || !header.startsWith('Bearer ')) return null;
    final token = header.substring(7).trim();
    return token.isEmpty ? null : token;
  }

  // ------------------------------------------------------------- catálogo

  /// Cafés da promoção (022-A): participantes do cupom; sem lista, todos os disponíveis.
  ApiResponse _promotionProducts(String id) {
    final problems = MockValidation.pathId(id);
    if (problems.isNotEmpty) return _validation(problems);
    final ids = _db.coupons.promotionProductIds(id);
    if (ids == null) return _error(404, 'promotion_not_found', 'Esta promoção não está mais valendo.');
    return ApiResponse(200, {
      'items': [
        for (final p in _db.products)
          if (p['isAvailable'] == true && (ids.isEmpty || ids.contains(p['id']))) _catalog.productJson(p),
      ],
    });
  }

  ApiResponse _products(Map<String, String> query) {
    final problems = MockValidation.productQuery(query);
    if (problems.isNotEmpty) return _validation(problems);
    final categoryId = query['categoryId'];
    final rawQ = query['q'];
    // Busca literal: % e _ são texto comum (no servidor, escapados no ILIKE).
    final q = rawQ == null ? null : MockValidation.stripControl(rawQ).trim().toLowerCase();
    final items = _db.products.where((p) {
      if (p['status'] == 'archived') return false; // 025: arquivado some do catálogo.
      final matchesCategory = categoryId == null || p['categoryId'] == categoryId;
      final matchesQuery = q == null ||
          q.isEmpty ||
          (p['name'] as String).toLowerCase().contains(q) ||
          (p['subtitle'] as String).toLowerCase().contains(q);
      return matchesCategory && matchesQuery;
    }).toList();
    return ApiResponse(200, {'items': [for (final p in items) _catalog.productJson(p)]});
  }

  ApiResponse _product(String id, String userId) {
    final problems = MockValidation.pathId(id);
    if (problems.isNotEmpty) return _validation(problems);
    final product = _db.findProduct(id);
    return product == null
        ? _error(404, 'product_not_found', 'Produto não encontrado.')
        : ApiResponse(200, {
            ..._catalog.productJson(product),
            'customization': _db.cart.customization.optionsJson(id),
            ..._db.ratings.productState(userId, id), // 019
          });
  }

  // --------------------------------------------------------------- pedidos

  /// Calcula os valores em centavos. Devolve o erro ou o resumo e as linhas.
  (ApiResponse? error, Json summary, List<Json> lines) _price(Json body, {String? userId}) {
    final rawItems = (body['items'] as List).cast<Map>();
    final lines = <Json>[];
    var subtotal = 0;
    for (final item in rawItems) {
      final product = _db.findProduct(item['productId'] as String);
      if (product == null) {
        return (_error(422, 'invalid_item', 'Item inválido no pedido.'), const {}, const []);
      }
      final size = item['size'] as String;
      final match = (product['sizes'] as List).cast<Json>().where((s) => s['code'] == size);
      if (match.isEmpty) {
        return (_error(422, 'invalid_size', 'Tamanho indisponível.'), const {}, const []);
      }
      if (product['isAvailable'] != true) {
        return (
          _error(422, 'product_unavailable', '${product['name']} está indisponível no momento.'),
          const {},
          const <Json>[],
        );
      }
      final quantity = item['quantity'] as int;
      final unitCents = ((match.first['price'] as num) * 100).round();
      subtotal += unitCents * quantity;
      lines.add({
        'productId': product['id'],
        'name': product['name'],
        'size': size,
        'quantity': quantity,
        'unitPrice': unitCents / 100,
      });
    }

    final isDelivery = body['deliveryType'] == DeliveryType.deliver.apiValue;
    final fee = isDelivery ? _db.map.feeCents(userId) : 0;
    final feeOriginal = isDelivery ? fee + 200 : 0;
    final discount = feeOriginal - fee;

    return (
      null,
      {
        'subtotal': subtotal / 100,
        'deliveryFeeOriginal': feeOriginal / 100,
        'deliveryFee': fee / 100,
        'discount': discount / 100,
        'discountLabel': discount > 0 ? '1 desconto aplicado' : null,
        'total': (subtotal + fee) / 100,
      },
      lines,
    );
  }

  ApiResponse? _checkOrderBody(Json body, {required bool order}) {
    final problems = MockValidation.orderBody(body, order: order);
    if (problems.isNotEmpty) return _validation(problems);
    final items = body['items'];
    if (items == null || (items as List).isEmpty) {
      return _error(400, 'empty_cart', 'Adicione ao menos um item.');
    }
    return null;
  }

  ApiResponse _quote(Json body, String userId) {
    final invalid = _checkOrderBody(body, order: false);
    if (invalid != null) return invalid;
    final (error, summary, _) = _price(body, userId: userId);
    return error ?? ApiResponse(200, summary);
  }

  ApiResponse _createOrder(String userId, Json body, String? key) {
    if (key == null || !MockValidation.idempotencyKey.hasMatch(key)) {
      return _validation([
        MockValidation.field('Idempotency-Key', key == null ? 'required' : 'format'),
      ]);
    }
    // 1.3.0 (007 R8): sem items o pedido é o carrinho; com items, o corpo obsoleto da 1.2.0.
    if (!body.containsKey('items')) return _db.cart.checkout(userId, body, key, _canonical(body));
    final invalid = _checkOrderBody(body, order: true);
    if (invalid != null) return invalid;

    final payment = body['paymentMethod'] as String;
    if (!PaymentMethod.values.any((p) => p.apiValue == payment)) {
      return _error(422, 'invalid_payment_method', 'Forma de pagamento inválida. Use Pix, crédito ou débito.');
    }
    final isDelivery = body['deliveryType'] == DeliveryType.deliver.apiValue;
    if (isDelivery && body['address'] == null) {
      return _error(422, 'address_required', 'Informe o endereço de entrega.');
    }

    final requestHash = _canonical(body);
    final previous = _db.idempotencyRecord(userId, key);
    if (previous != null) {
      if (previous.requestHash != requestHash) {
        return _error(422, 'idempotency_key_reused',
            'Esta tentativa de compra já foi usada com outro pedido. Revise o carrinho e tente de novo.');
      }
      return ApiResponse(201, _db.findOrder(previous.orderId), const {'idempotent-replayed': 'true'});
    }

    final (error, summary, lines) = _price(body, userId: userId);
    if (error != null) return error;

    final address = body['address'] as Map?;
    final order = _db.createOrder(
      userId: userId,
      deliveryType: body['deliveryType'] as String,
      address: address == null ? null : {'title': address['title'], 'line': address['line']},
      paymentMethod: payment,
      items: lines,
      summary: summary,
      idempotencyKey: key,
      requestHash: requestHash,
    );
    return ApiResponse(201, order);
  }

  /// Consulta sem efeito colateral: confere o dono antes e nunca muda o pedido (FR-007).
  ApiResponse _getOrder(String userId, String id) {
    final order = _ownedOrder(userId, id);
    if (order is Json) _db.delivery.tick(order); // 016 R3: prazos também na leitura
    if (order is Json) _db.delivery.settleIfDue(order); // 017 R4
    if (order is Json) _db.documents.ensure(order); // 018: Pix aprovado depois
    return order is ApiResponse ? order : ApiResponse(200, _db.ratings.decorate(_db.cart.withPix(order as Json)));
  }

  /// 016: ação sobre um pedido do próprio cliente (404 para os outros).
  ApiResponse _withOrder(String userId, String id, ApiResponse Function(Json order) action) {
    final order = _ownedOrder(userId, id);
    return order is ApiResponse ? order : action(order as Json);
  }

  ApiResponse _demo(ApiResponse Function() action) =>
      demoMode ? action() : _error(403, 'demo_disabled', 'Operação de demonstração indisponível.');

  ApiResponse _sweep(Json body) {
    final raw = body['now'];
    final now = raw == null ? _db.now().toUtc() : (raw is String ? DateTime.tryParse(raw)?.toUtc() : null);
    if (now == null) return _validation([MockValidation.field('now', 'format')]);
    return ApiResponse(200, {'closed': _db.delivery.sweep(now)});
  }

  ApiResponse _orderMap(String userId, String id) {
    final order = _ownedOrder(userId, id);
    return order is ApiResponse ? order : _db.map.orderMap(order as Json);
  }

  ApiResponse _advance(String userId, String id) {
    if (!demoMode) return _error(403, 'demo_disabled', 'Operação de demonstração indisponível.');
    final order = _ownedOrder(userId, id);
    if (order is ApiResponse) return order;
    return ApiResponse(200, _db.cart.withPix(_db.advanceOrder(order as Json)));
  }

  /// O pedido do cliente, ou a resposta de erro (`400` id inválido, `404` inexistente ou de outro).
  Object _ownedOrder(String userId, String id) {
    final problems = MockValidation.pathId(id);
    if (problems.isNotEmpty) return _validation(problems);
    final order = _db.findOrder(id);
    if (order == null || order['userId'] != userId) {
      return _error(404, 'order_not_found', 'Pedido não encontrado.');
    }
    return order;
  }

  // --------------------------------------------------------- demonstração

  /// ADM pela sessão (aba Demonstração, 024): o id da conta, ou `null`.
  String? _demoAdmin(String? authorization) {
    if (!demoMode) return null;
    final token = _bearer(authorization);
    final userId = token == null ? null : _db.userForToken(token);
    return userId != null && _db.admin.isAdmin(userId) ? userId : null;
  }

  /// Chave certa ou sessão de ADM (024). O reset do ADM entra no registro depois de restaurar.
  ApiResponse _reset(String? key, String? authorization) {
    final expected = demoKey;
    final byKey = demoMode && expected != null && key != null && _constantTimeEquals(key, expected);
    final adminId = byKey ? null : _demoAdmin(authorization);
    if (!byKey && adminId == null) {
      return _error(403, 'demo_disabled', 'Operação de demonstração indisponível.');
    }
    _db.reset();
    if (adminId != null) _db.admin.record(adminId, 'demo.reset', 'system');
    return const ApiResponse(204);
  }

  static bool _constantTimeEquals(String a, String b) {
    final x = utf8.encode(a);
    final y = utf8.encode(b);
    var diff = x.length ^ y.length;
    for (var i = 0; i < y.length; i++) {
      diff |= (i < x.length ? x[i] : 0) ^ y[i];
    }
    return diff == 0;
  }

  // --------------------------------------------------------------- comum

  /// Corpo normalizado (chaves em ordem) para comparar repetições com a mesma chave.
  static String _canonical(Object? value) {
    if (value is Map) {
      final keys = value.keys.map((k) => k.toString()).toList()..sort();
      return '{${keys.map((k) => '${jsonEncode(k)}:${_canonical(value[k])}').join(',')}}';
    }
    if (value is List) return '[${value.map(_canonical).join(',')}]';
    return jsonEncode(value);
  }

  ApiResponse _validation(List<Json> fields) =>
      _error(400, 'validation_error', 'Dados inválidos.', {'fields': fields});

  ApiResponse _error(int status, String code, String message, [Json? details]) => ApiResponse(
        status,
        {
          'error': {'code': code, 'message': message, if (details != null) 'details': details},
        },
      );
}
