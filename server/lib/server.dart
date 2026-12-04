/// Servidor de demonstração do Coffee Shop (spec 002). Contrato 1.6.0 (onda 7: 024–030).
library;

import 'package:shelf/shelf.dart';
import 'package:shelf_router/shelf_router.dart';

import 'src/address/address_routes.dart';
import 'src/admin/admin_guard.dart';
import 'src/auth/account_state.dart';
import 'src/admin/admin_routes.dart';
import 'src/admin/coupon_admin_routes.dart';
import 'src/admin/dashboard_routes.dart';
import 'src/courier/courier_routes.dart';
import 'src/chat/chat_routes.dart';
import 'src/admin/status_routes.dart';
import 'src/admin/fee_admin_routes.dart';
import 'src/admin/user_admin_routes.dart';
import 'src/admin/courier_admin_routes.dart';
import 'src/admin/rating_admin_routes.dart';
import 'src/admin/menu_admin_routes.dart';
import 'src/admin/review_admin_routes.dart';
import 'src/app_context.dart';
import 'src/auth/auth_routes.dart';
import 'src/auth/password_hasher.dart';
import 'src/auth/session_service.dart';
import 'src/avatars/avatar_routes.dart';
import 'src/cart/cart_routes.dart';
import 'src/coupons/coupon_routes.dart';
import 'src/catalog/catalog_routes.dart';
import 'src/catalog/review_routes.dart';
import 'src/notifications/notification_routes.dart';
import 'src/auth/profile_routes.dart';
import 'src/privacy/privacy_routes.dart';
import 'src/orders/order_history.dart';
import 'src/config.dart';
import 'src/db/database.dart';
import 'src/demo/demo_inter_screens.dart';
import 'src/demo/demo_routes.dart';
import 'src/health/health_routes.dart';
import 'src/http/auth.dart';
import 'src/http/body_limit.dart';
import 'src/http/contract_version.dart';
import 'src/http/cors.dart';
import 'src/http/debug_delay.dart';
import 'src/http/error_boundary.dart';
import 'src/http/json_only.dart';
import 'src/http/metrics.dart';
import 'src/http/request_log.dart';
import 'src/http/responses.dart';
import 'src/legal/legal_routes.dart';
import 'src/legal/terms_gate.dart';
import 'src/map/map_routes.dart';
import 'src/orders/order_routes.dart';
import 'src/fiscal/document_routes.dart';
import 'src/orders/cancel_routes.dart';
import 'src/orders/delivery_routes.dart';
import 'src/payments/pix_routes.dart';
import 'src/seed/seed_base.dart';

export 'src/address/cep_provider.dart';
export 'src/admin/admin_guard.dart';
export 'src/auth/account_state.dart';
export 'src/admin/audit_log.dart';
export 'src/admin/status_routes.dart';
export 'src/http/metrics.dart';
export 'src/cart/customization.dart';
export 'src/coupons/coupon_pricing.dart';
export 'src/coupons/coupon_service.dart';
export 'src/app_context.dart';
export 'src/auth/external_identity.dart';
export 'src/auth/password_hasher.dart';
export 'src/auth/session_service.dart';
export 'src/config.dart';
export 'src/db/database.dart';
export 'src/legal/legal_texts.dart';
export 'src/map/map_provider.dart';
export 'src/map/map_service.dart';
export 'src/map/osm_map_provider.dart';
export 'src/map/palmas_area.dart';
export 'src/map/route_math.dart';
export 'src/payments/br_code.dart';
export 'src/payments/card_brand.dart';
export 'src/payments/card_vault.dart';
export 'src/payments/gateway_confirmation.dart';
export 'src/payments/payment_gateway.dart';
export 'src/payments/pix_gateway.dart';
export 'src/payments/pix_settler.dart';
export 'src/orders/delivery_routes.dart' show DeliverySweeper, DeliveryRoutes;
export 'src/orders/cancel_routes.dart' show CancellationSettler, CancelRoutes;
export 'src/fiscal/access_key.dart';
export 'src/fiscal/fiscal_issuer.dart';
export 'src/fiscal/invoice_service.dart' show InvoiceRetrier, InvoiceService;
export 'src/fiscal/xml_text.dart';
export 'src/orders/delivery_closing.dart';
export 'src/orders/refund_policy.dart';
export 'src/seed/seed_base.dart';

/// Caminhos conhecidos da API (sem `/v1`), para separar `404` de `405` e saber quem pede sessão.
final _known = <RegExp>[
  for (final p in const [
    r'health',
    r'auth/login',
    r'auth/logout',
    r'auth/register',
    r'auth/external',
    r'auth/remembered',
    r'auth/resume',
    r'auth/password/forgot',
    r'auth/password/reset',
    r'me',
    r'me/avatar',
    r'me/legal-acceptance',
    r'me/address',
    r'me/address/locate',
    r'me/address/preview',
    r'avatars/[^/]+',
    r'legal',
    r'legal/[^/]+',
    r'cep/[^/]+',
    r'categories',
    r'products',
    r'products/[^/]+',
    r'products/[^/]+/reviews',
    r'me/favorites',
    r'me/favorites/[^/]+',
    r'me/recommendation',
    r'catalog/products',
    r'catalog/popular',
    r'me/cart',
    r'me/cart/items',
    r'me/cart/items/[^/]+',
    r'me/cards',
    r'promotions',
    r'promotions/[^/]+/products',
    r'me/coupons',
    r'me/coupons/[^/]+',
    r'me/cart/coupon',
    r'orders',
    r'orders/quote',
    r'orders/[^/]+',
    r'orders/[^/]+/map',
    r'orders/[^/]+/(received|door-seen)',
    r'demo/orders/[^/]+/(courier|review)',
    r'demo/deliveries/sweep',
    r'orders/[^/]+/(cancellation|cancel|refund)',
    r'demo/orders/[^/]+/cancellation/settle',
    r'orders/[^/]+/(receipt|invoice)',
    r'orders/[^/]+/invoice/(pdf|xml)',
    r'demo/nfce',
    r'me/reviews/products/[^/]+',
    r'orders/[^/]+/rating',
    r'me/notifications',
    r'me/notifications/(unread-count|read-all)',
    r'me/notifications/[^/]+/read',
    r'me/(email|password|orders|data-export|deletion|delete)',
    r'me/cards/[^/]+',
    r'demo/pix/[^/]+/expiring',
    r'orders/[^/]+/pix',
    r'orders/[^/]+/pix/(renew|cancel)',
    r'demo/orders/[^/]+/pix/settle',
    r'demo/orders/[^/]+/advance',
    r'demo/reset',
    r'demo/inbox',
    r'demo/inter-screens',
    r'demo/legal/[^/]+/publish',
    // 024 (1.6.0): Painel de ADM.
    r'admin/(dashboard|orders|audit|demo)',
    // 025 (1.6.0): operação.
    r'admin/(products|categories|extras|promotions|coupons|fees|reviews|beans)',
    // 026: pessoas e moderação (e a análise da 030).
    r'admin/(users|couriers|ratings)',
    r'admin/(users|couriers|ratings)/[^/]+',
    r'admin/users/[^/]+/(password-reset|unlock|suspend|reactivate|review|role)',
    r'admin/users/[^/]+/review/end',
    r'admin/ratings/[^/]+/(block|unblock|feature)',
    r'admin/(products|categories|extras|promotions|coupons|reviews)/[^/]+',
    r'admin/products/[^/]+/image',
    r'admin/reviews/[^/]+/decision',
    r'product-images/[^/]+',
    r'admin/orders/[^/]+',
    // 027: monitoramento.
    r'admin/dashboard/(summary|rankings|regions)',
    r'admin/status',
    // 028: painel do entregador e a designação pelo ADM.
    r'courier/(available|deliveries|history|position)',
    r'courier/trip/start',
    r'courier/deliveries/[^/]+/(take|return|marks)',
    r'admin/orders/[^/]+/courier',
    // 029: chat da entrega.
    r'orders/[^/]+/chat',
    r'orders/[^/]+/chat/messages',
    r'courier/deliveries/[^/]+/chat',
    r'courier/deliveries/[^/]+/chat/messages',
    r'admin/chats',
    r'admin/chats/[^/]+',
  ])
    RegExp('^v1/$p\$'),
];

/// Rotas públicas (método + caminho, ou prefixo com `*`). As demais rotas conhecidas pedem sessão.
const _public = {
  'GET v1/health',
  'POST v1/auth/login',
  'POST v1/auth/register',
  'POST v1/auth/external',
  'POST v1/auth/remembered',
  'POST v1/auth/resume',
  'POST v1/auth/password/forgot',
  'POST v1/auth/password/reset',
  'POST v1/demo/reset',
  'GET v1/demo/inbox',
  'GET v1/demo/nfce',
  'GET v1/legal',
};

bool _isKnown(String path) => _known.any((r) => r.hasMatch(path));

bool _isPublic(Request r) {
  final path = r.url.path;
  if (_public.contains('${r.method} $path')) return true;
  if (r.method == 'GET' && (path.startsWith('v1/legal/') || path.startsWith('v1/avatars/') || path.startsWith('v1/product-images/'))) return true;
  if (r.method == 'POST' && path.startsWith('v1/demo/legal/')) return true;
  return false;
}

bool _isAvatarUpload(Request r) =>
    r.method == 'PUT' && (r.url.path == 'v1/me/avatar' || RegExp(r'^v1/admin/products/[^/]+/image$').hasMatch(r.url.path));

/// Monta o handler completo na ordem da 002 research S2:
/// log → erro → CORS → versão → atraso → limite de corpo → JSON → sessão → aceite dos termos → rotas.
Handler buildHandler(AppContext ctx, {StatusRoutes? status}) {
  final auth = AuthRoutes(ctx);
  final catalog = CatalogRoutes(ctx);
  final orders = OrderRoutes(ctx);
  final health = HealthRoutes(ctx);
  final demo = DemoRoutes(ctx, SeedBase(ctx.db, ctx.hasher));
  final avatars = AvatarRoutes(ctx);
  final legal = LegalRoutes(ctx);
  final address = AddressRoutes(ctx);
  final cart = CartRoutes(ctx);
  final coupons = CouponRoutes(ctx);
  final pix = PixRoutes(ctx);
  final cards = CardRoutes(ctx);
  final maps = MapRoutes(ctx);
  final deliveries = DeliveryRoutes(ctx);
  final cancels = CancelRoutes(ctx);
  final documents = DocumentRoutes(ctx);
  final reviews = ReviewRoutes(ctx);
  final notifications = NotificationRoutes(ctx);
  final profile = ProfileRoutes(ctx);
  final history = OrderHistoryRoutes(ctx);
  final privacy = PrivacyRoutes(ctx, profile);
  final admin = AdminRoutes(ctx);
  final guard = AdminGuard(ctx);
  final menuAdmin = MenuAdminRoutes(ctx);
  final couponAdmin = CouponAdminRoutes(ctx);
  final feeAdmin = FeeAdminRoutes(ctx, guard);
  final reviewAdmin = ReviewAdminRoutes(ctx);
  final userAdmin = UserAdminRoutes(ctx, guard); // 026
  final courierAdmin = CourierAdminRoutes(ctx, userAdmin);
  final ratingAdmin = RatingAdminRoutes(ctx);
  final courier = CourierRoutes(ctx, guard); // 028
  final chat = ChatRoutes(ctx); // 029
  final dashboard = DashboardRoutes(ctx); // 027
  final statusRoutes = status ?? StatusRoutes(ctx);

  final router = Router(notFoundHandler: (Request request) {
    return _isKnown(request.url.path)
        ? apiError(405, 'method_not_allowed', 'Método não permitido nesta rota.')
        : apiError(404, 'not_found', 'Rota não encontrada.');
  })
    ..get('/v1/health', health.health)
    ..post('/v1/auth/login', auth.login)
    ..post('/v1/auth/register', auth.register)
    ..post('/v1/auth/external', auth.external)
    ..post('/v1/auth/remembered', auth.remembered)
    ..post('/v1/auth/resume', auth.resume)
    ..post('/v1/auth/logout', auth.logout)
    ..post('/v1/auth/password/forgot', auth.forgot)
    ..post('/v1/auth/password/reset', auth.resetPassword)
    ..get('/v1/me', auth.me)
    ..patch('/v1/me', profile.update)
    ..put('/v1/me/email', profile.changeEmail)
    ..put('/v1/me/password', profile.changePassword)
    ..get('/v1/me/orders', history.list)
    ..post('/v1/me/data-export', privacy.export)
    ..get('/v1/me/deletion', privacy.preview)
    ..post('/v1/me/delete', privacy.delete)
    ..put('/v1/me/avatar', avatars.upload)
    ..delete('/v1/me/avatar', avatars.remove)
    ..get('/v1/avatars/<id>', avatars.get)
    ..get('/v1/legal', legal.versions)
    ..get('/v1/legal/<type>', legal.document)
    ..post('/v1/me/legal-acceptance', legal.accept)
    ..get('/v1/cep/<cep>', address.cep)
    ..put('/v1/me/address', address.save)
    ..post('/v1/me/address/locate', address.locate)
    ..post('/v1/me/address/preview', address.preview)
    ..get('/v1/categories', catalog.categories)
    ..get('/v1/products', catalog.products)
    ..get('/v1/products/<id>', catalog.product)
    ..get('/v1/products/<id>/reviews', catalog.reviews)
    ..get('/v1/me/favorites', catalog.favorites)
    ..put('/v1/me/favorites/<id>', catalog.addFavorite)
    ..delete('/v1/me/favorites/<id>', catalog.removeFavorite)
    ..get('/v1/me/recommendation', catalog.recommendation)
    ..get('/v1/catalog/products', catalog.search)
    ..get('/v1/catalog/popular', catalog.popular)
    ..get('/v1/promotions', catalog.promotions)
    ..get('/v1/promotions/<id>/products', catalog.promotionProducts)
    ..get('/v1/me/coupons', coupons.wallet)
    ..put('/v1/me/coupons/<code>', coupons.save)
    ..put('/v1/me/cart/coupon', coupons.apply)
    ..delete('/v1/me/cart/coupon', coupons.remove)
    ..get('/v1/me/cart', cart.get)
    ..post('/v1/me/cart/items', cart.add)
    ..put('/v1/me/cart/items/<lineId>', cart.edit)
    ..patch('/v1/me/cart/items/<lineId>', cart.update)
    ..delete('/v1/me/cart/items/<lineId>', cart.remove)
    ..get('/v1/me/cards', cards.list)
    ..post('/v1/me/cards', cards.create)
    ..delete('/v1/me/cards/<id>', cards.remove)
    ..post('/v1/orders/quote', orders.quote)
    ..post('/v1/orders', orders.create)
    ..get('/v1/orders/<id>', orders.get)
    ..get('/v1/orders/<id>/map', maps.orderMap)
    ..post('/v1/orders/<id>/received', deliveries.received)
    ..post('/v1/orders/<id>/door-seen', deliveries.doorSeen)
    ..post('/v1/demo/orders/<id>/courier', deliveries.courier)
    ..post('/v1/demo/orders/<id>/review', deliveries.review)
    ..post('/v1/demo/deliveries/sweep', deliveries.sweep)
    ..get('/v1/orders/<id>/cancellation', cancels.quote)
    ..post('/v1/orders/<id>/cancel', cancels.cancel)
    ..post('/v1/orders/<id>/refund', cancels.refund)
    ..post('/v1/demo/orders/<id>/cancellation/settle', cancels.settle)
    ..get('/v1/orders/<id>/receipt', documents.receipt)
    ..get('/v1/orders/<id>/invoice', documents.invoice)
    ..get('/v1/orders/<id>/invoice/pdf', documents.invoicePdf)
    ..get('/v1/orders/<id>/invoice/xml', documents.invoiceXml)
    ..get('/v1/demo/nfce', documents.nfcePage)
    ..put('/v1/me/reviews/products/<id>', reviews.saveProductReview)
    ..put('/v1/orders/<id>/rating', reviews.saveOrderRating)
    // 020: notificações (fixas antes da que tem parâmetro).
    ..get('/v1/me/notifications', notifications.list)
    ..get('/v1/me/notifications/unread-count', notifications.unreadCount)
    ..post('/v1/me/notifications/read-all', notifications.readAll)
    ..post('/v1/me/notifications/<id>/read', notifications.read)
    ..post('/v1/demo/pix/<id>/expiring', pix.expiring)
    ..get('/v1/orders/<id>/pix', pix.get)
    ..post('/v1/orders/<id>/pix/renew', pix.renew)
    ..post('/v1/orders/<id>/pix/cancel', pix.cancel)
    ..post('/v1/demo/orders/<id>/pix/settle', pix.settle)
    ..post('/v1/demo/orders/<id>/advance', orders.advance)
    ..post('/v1/demo/reset', demo.reset)
    ..get('/v1/demo/inbox', demo.inbox)
    ..post('/v1/demo/inter-screens', DemoInterScreens(ctx).force)
    ..post('/v1/demo/legal/<type>/publish', demo.publishLegal)
    // 024: Painel de ADM (o papel é conferido pelo AdminGuard).
    ..get('/v1/admin/dashboard', admin.dashboard)
    // 027: monitoramento.
    ..get('/v1/admin/dashboard/summary', dashboard.summary)
    ..get('/v1/admin/dashboard/rankings', dashboard.rankings)
    ..get('/v1/admin/dashboard/regions', dashboard.regions)
    ..get('/v1/admin/status', statusRoutes.status)
    // 028: painel do entregador (o papel é conferido pelo `requireCourier`).
    ..get('/v1/courier/available', courier.available)
    ..get('/v1/courier/deliveries', courier.deliveries)
    ..get('/v1/courier/history', courier.history)
    ..post('/v1/courier/position', courier.position)
    ..post('/v1/courier/trip/start', courier.startTrip)
    ..post('/v1/courier/deliveries/<id>/take', courier.take)
    ..post('/v1/courier/deliveries/<id>/return', courier.giveBack)
    ..post('/v1/courier/deliveries/<id>/marks', courier.mark)
    ..post('/v1/admin/orders/<id>/courier', (Request r, String id) => courier.assign(r, id, admin.order))
    // 029: chat da entrega.
    ..get('/v1/orders/<id>/chat', chat.customerThread)
    ..post('/v1/orders/<id>/chat/messages', chat.customerSend)
    ..get('/v1/courier/deliveries/<id>/chat', chat.courierThread)
    ..post('/v1/courier/deliveries/<id>/chat/messages', chat.courierSend)
    ..get('/v1/admin/chats', chat.adminList)
    ..get('/v1/admin/chats/<id>', chat.adminThread)
    ..get('/v1/admin/orders', admin.orders)
    ..get('/v1/admin/orders/<id>', admin.order)
    ..get('/v1/admin/audit', admin.audit)
    ..get('/v1/admin/demo', admin.demo)
    // 025: operação.
    ..get('/v1/admin/products', menuAdmin.products)
    ..post('/v1/admin/products', menuAdmin.createProduct)
    ..get('/v1/admin/products/<id>', menuAdmin.product)
    ..put('/v1/admin/products/<id>', menuAdmin.updateProduct)
    ..delete('/v1/admin/products/<id>', menuAdmin.deleteProduct)
    ..put('/v1/admin/products/<id>/image', menuAdmin.uploadImage)
    ..get('/v1/product-images/<id>', menuAdmin.image)
    ..get('/v1/admin/beans', menuAdmin.beans)
    ..get('/v1/admin/categories', menuAdmin.categories)
    ..post('/v1/admin/categories', (Request r) => menuAdmin.saveCategory(r))
    ..put('/v1/admin/categories/<id>', (Request r, String id) => menuAdmin.saveCategory(r, id))
    ..get('/v1/admin/extras', menuAdmin.extras)
    ..post('/v1/admin/extras', (Request r) => menuAdmin.saveExtra(r))
    ..put('/v1/admin/extras/<id>', (Request r, String id) => menuAdmin.saveExtra(r, id))
    ..get('/v1/admin/promotions', couponAdmin.promotions)
    ..post('/v1/admin/promotions', (Request r) => couponAdmin.savePromotion(r))
    ..put('/v1/admin/promotions/<id>', (Request r, String id) => couponAdmin.savePromotion(r, id))
    ..get('/v1/admin/coupons', couponAdmin.coupons)
    ..post('/v1/admin/coupons', (Request r) => couponAdmin.saveCoupon(r))
    ..get('/v1/admin/coupons/<id>', couponAdmin.coupon)
    ..put('/v1/admin/coupons/<id>', (Request r, String id) => couponAdmin.saveCoupon(r, id))
    ..get('/v1/admin/users', (Request r) => userAdmin.list(r))
    ..get('/v1/admin/users/<id>', userAdmin.get)
    ..post('/v1/admin/users/<id>/password-reset', userAdmin.passwordReset)
    ..post('/v1/admin/users/<id>/unlock', userAdmin.unlock)
    ..post('/v1/admin/users/<id>/suspend', userAdmin.suspend)
    ..post('/v1/admin/users/<id>/reactivate', userAdmin.reactivate)
    ..post('/v1/admin/users/<id>/review', userAdmin.startReview)
    ..post('/v1/admin/users/<id>/review/end', userAdmin.endReview)
    ..put('/v1/admin/users/<id>/role', userAdmin.setRole)
    ..get('/v1/admin/couriers', courierAdmin.list)
    ..get('/v1/admin/couriers/<id>', courierAdmin.get)
    ..get('/v1/admin/ratings', ratingAdmin.list)
    ..post('/v1/admin/ratings/<id>/block', ratingAdmin.block)
    ..post('/v1/admin/ratings/<id>/unblock', ratingAdmin.unblock)
    ..post('/v1/admin/ratings/<id>/feature', ratingAdmin.feature)
    ..delete('/v1/admin/ratings/<id>', ratingAdmin.delete)
    ..get('/v1/admin/fees', feeAdmin.fees)
    ..put('/v1/admin/fees', feeAdmin.update)
    ..get('/v1/admin/reviews', reviewAdmin.queue)
    ..get('/v1/admin/reviews/<id>', reviewAdmin.detail)
    ..post('/v1/admin/reviews/<id>/decision', reviewAdmin.decide);

  return const Pipeline()
      .addMiddleware(requestLog(out: ctx.log))
      .addMiddleware(metricsMiddleware(ctx.metrics, ctx.db, ctx.now)) // 027: tempo e erros por código
      .addMiddleware(errorBoundary(out: ctx.log))
      .addMiddleware(cors())
      .addMiddleware(contractVersion())
      .addMiddleware(debugDelay(ctx.config.debugDelay, demoMode: ctx.config.demoMode))
      .addMiddleware(bodyLimit(skip: _isAvatarUpload))
      .addMiddleware(jsonOnly(skip: _isAvatarUpload))
      .addMiddleware(requireSession(
        sessions: ctx.sessions,
        log: ctx.log,
        needsSession: (r) => _isKnown(r.url.path) && !_isPublic(r),
      ))
      .addMiddleware(AccountState(ctx).gate()) // 030: em análise ou bloqueada, em toda chamada
      .addMiddleware(termsGate(ctx))
      .addMiddleware(guard.requireAdmin(applies: (r) => _isKnown(r.url.path) && r.url.path.startsWith('v1/admin/')))
      .addMiddleware(guard.demoGuard(applies: _isGuardedDemo))
      .addMiddleware(courier.requireCourier(applies: (r) => _isKnown(r.url.path) && r.url.path.startsWith('v1/courier/')))
      .addHandler(router.call);
}

/// Cria o contexto padrão a partir da configuração.
AppContext createContext(Config config, {DateTime Function()? now, void Function(String)? log}) {
  final clock = now ?? DateTime.now;
  final db = Database(config);
  return AppContext(
    config: config,
    db: db,
    hasher: PasswordHasher(cost: config.bcryptCost),
    sessions: SessionService(db, ttl: config.sessionTtl, now: clock),
    now: clock,
    log: log ?? print,
  );
}

/// `/demo/*` que exigem papel ADM (024 FR-013). Ficam de fora: a caixa da recuperação de senha
/// (sem sessão), a página do QR da NFC-e (aberta pelo cliente), e o reset e a nova versão dos termos,
/// que aceitam a chave das suítes ou um ADM (conferido na própria rota).
bool _isGuardedDemo(Request r) {
  final path = r.url.path;
  if (!path.startsWith('v1/demo/') || !_isKnown(path)) return false;
  return !(path == 'v1/demo/inbox' ||
      path == 'v1/demo/nfce' ||
      path == 'v1/demo/reset' ||
      path.startsWith('v1/demo/legal/'));
}
