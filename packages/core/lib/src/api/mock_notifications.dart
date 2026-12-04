import '../models/models.dart';
import 'api_client.dart';
import 'mock_database.dart';
import 'mock_validation.dart';

/// Notificações no simulador (020), com as mesmas regras do servidor (`NotificationService` e
/// `NotificationRoutes`): criadas pelos eventos, uma por pedido e tipo (menos "não encontrou
/// você", aviso do Pix e chat), só da própria conta, 30 dias, 20 por vez com cursor.
class MockNotifications {
  MockNotifications(this._db);
  final MockDatabase _db;

  final _items = <Json>[];

  /// 021-B.
  List<Json> allOf(String userId) => [for (final n in _items) if (n['userId'] == userId) n];
  void forgetUser(String userId) => _items.removeWhere((n) => n['userId'] == userId);
  int _seq = 0;

  void reset() {
    _items.clear();
    _seq = 0;
  }

  static const _repeatable = {'courier_absent_retry', 'pix_expiring', 'chat_message'};
  static const retention = Duration(days: 30);

  static String _money(num value) {
    final cents = (value * 100).round();
    return 'R\$ ${cents ~/ 100},${(cents % 100).toString().padLeft(2, '0')}';
  }

  /// Mesmos textos do servidor (FR-004).
  static ({String title, String body, String screen}) text(String type, String number,
      {num? amount, String? cancelReason}) {
    final v = _money(amount ?? 0);
    final p = 'Pedido $number';
    return switch (type) {
      'order_confirmed' => (title: 'Pedido confirmado', body: '$p: pagamento aprovado. Já estamos preparando seu café.', screen: 'order_detail'),
      'ready_for_pickup' => (title: 'Seu pedido está pronto para retirada', body: '$p: é só passar no balcão.', screen: 'order_detail'),
      'out_for_delivery' => (title: 'Seu pedido saiu para entrega', body: '$p: acompanhe o entregador no mapa.', screen: 'order_detail'),
      'at_door' => (title: 'Seu café está na porta!', body: '$p: o entregador chegou.', screen: 'order_detail'),
      'delivered' => (title: 'Pedido entregue. Bom café!', body: '$p concluído.', screen: 'order_detail'),
      'payment_refunded' => (title: 'O valor de $v foi estornado', body: '$p: o pagamento não foi concluído e o valor voltou para você.', screen: 'order_detail'),
      'order_cancelled' => (title: 'Pedido cancelado', body: '$p cancelado por você.', screen: 'order_detail'),
      'courier_absent_retry' => (title: 'O entregador não encontrou você. Ele vai tentar de novo em breve.', body: '$p.', screen: 'order_detail'),
      'delivery_cancelled' => (
          title: cancelReason == 'refused' ? 'Pedido recusado' : 'Não encontramos você no endereço. O pedido foi cancelado.',
          body: '$p: o reembolso aparece no detalhamento.',
          screen: 'order_detail'
        ),
      'refund_available' => (title: 'Reembolso disponível: $v', body: '$p: toque para solicitar.', screen: 'order_detail'),
      'refund_completed' => (title: 'Reembolso concluído: $v', body: '$p: o valor foi devolvido.', screen: 'order_detail'),
      'pix_expiring' => (title: 'Seu Pix expira em 2 minutos', body: '$p: pague antes que o código vença.', screen: 'pix'),
      'invoice_issued' => (title: 'Nota fiscal disponível (demonstração)', body: '$p: baixe o PDF ou o XML no detalhamento.', screen: 'order_detail'),
      'rate_order' => (title: 'Conte como foi seu pedido', body: '$p: avalie o pedido e os cafés.', screen: 'order_rating'),
      _ => (title: 'Nova mensagem do entregador', body: '$p.', screen: 'chat'),
    };
  }

  /// Cria a notificação do pedido para o dono dele (idempotente por pedido e tipo).
  /// 029: aviso do chat para o outro lado (cliente ou entregador), um por conversa até ser lido.
  void chat(String userId, String orderId, {required bool fromCustomer}) {
    if (_items.any((n) => n['userId'] == userId && n['type'] == 'chat_message' && (n['link'] as Json)['orderId'] == orderId && n['read'] != true)) {
      return;
    }
    final seq = ++_seq;
    _items.add({
      'id': 'ntf_$seq',
      'seq': seq,
      'userId': userId,
      'type': 'chat_message',
      'title': fromCustomer ? 'Nova mensagem do cliente' : 'Nova mensagem do entregador',
      'body': 'Pedido ${orderId.replaceFirst('ord_', '')}.',
      'link': {'screen': 'chat', 'orderId': orderId},
      'read': false,
      'createdAt': _db.now().toUtc().toIso8601String(),
    });
  }

  void emit(Json order, String type, {num? amount}) {
    final orderId = order['id'] as String;
    if (!_repeatable.contains(type) && _items.any((n) => (n['link'] as Json)['orderId'] == orderId && n['type'] == type)) {
      return;
    }
    final reason = (order['cancellation'] as Json?)?['reason'] as String?;
    final t = text(type, orderId.startsWith('ord_') ? orderId.substring(4) : orderId, amount: amount, cancelReason: reason);
    final seq = ++_seq;
    _items.add({
      'id': 'ntf_$seq',
      'seq': seq,
      'userId': order['userId'],
      'type': type,
      'title': t.title,
      'body': t.body,
      'link': {'screen': t.screen, 'orderId': orderId},
      'read': false,
      'createdAt': _db.now().toUtc().toIso8601String(),
    });
  }

  /// Avisos de uma mudança de status que o cliente vê (a marcação escondida não passa aqui).
  void onStatus(Json order, String before) {
    final after = order['status'] as String;
    if (before == after) return;
    switch (after) {
      case 'ready_for_pickup':
        emit(order, 'ready_for_pickup');
      case 'on_the_way':
        emit(order, 'out_for_delivery');
      case 'at_door':
        emit(order, 'at_door');
      case 'delivered' || 'completed' || 'picked_up':
        if (const {'delivered', 'completed', 'picked_up'}.contains(before)) return;
        emit(order, 'delivered');
        emit(order, 'rate_order');
    }
  }

  Iterable<Json> _mine(String userId) {
    final since = _db.now().toUtc().subtract(retention);
    return _items.reversed.where((n) => n['userId'] == userId && DateTime.parse(n['createdAt'] as String).isAfter(since));
  }

  static Json _json(Json n) => {for (final e in n.entries) if (e.key != 'userId' && e.key != 'seq') e.key: e.value};

  ApiResponse list(String userId, Map<String, String> query) {
    final rawLimit = query['limit'];
    final limit = rawLimit == null ? 20 : int.tryParse(rawLimit);
    final cursor = query['cursor'];
    final problems = [
      if (limit == null || limit < 1 || limit > 20) {'field': 'limit', 'rule': 'range'},
      if (cursor != null && !RegExp(r'^[0-9]{1,18}$').hasMatch(cursor)) {'field': 'cursor', 'rule': 'format'},
    ];
    if (problems.isNotEmpty) return MockDatabase.validation(problems);
    final before = cursor == null ? null : int.parse(cursor);
    final rows = _mine(userId).where((n) => before == null || (n['seq'] as int) < before).take(limit! + 1).toList();
    final more = rows.length > limit;
    final page = more ? rows.sublist(0, limit) : rows;
    return ApiResponse(200, {
      'items': [for (final n in page) _json(n)],
      'nextCursor': more ? '${page.last['seq']}' : null,
    });
  }

  ApiResponse unreadCount(String userId) {
    final forced = _takeInterScreen(userId);
    return ApiResponse(200, {
      'count': _mine(userId).where((n) => n['read'] == false).length,
      if (forced != null) 'demoInterScreen': forced,
    });
  }

  // 024 (dono, 2026-12-04): inter telas forçadas pelo ADM para todas as contas de cliente e
  // entregador, nunca para ADM. Cada conta vê cada envio uma vez, em até 2 minutos.
  static const interScreens = {
    'no_internet',
    'server_down',
    'unexpected_error',
    'product_unavailable',
    'order_not_found',
    'not_found',
  };
  final _forced = <Json>[];
  final _seenForced = <String, Set<String>>{};
  var _forcedSeq = 0;

  /// `POST /demo/inter-screens` (o papel ADM e o `DEMO_MODE` já foram conferidos).
  ApiResponse forceInterScreen(Json body) {
    final screen = body['screen'];
    if (screen is! String || !interScreens.contains(screen)) {
      return MockDatabase.validation([MockValidation.field('screen', 'invalid')]);
    }
    final expires = _db.now().toUtc().add(const Duration(minutes: 2));
    _forcedSeq++;
    final item = {'id': 'dis_$_forcedSeq', 'screen': screen, 'expiresAt': expires.toIso8601String()};
    _forced.add({...item, 'expires': expires});
    return ApiResponse(201, item);
  }

  Json? _takeInterScreen(String userId) {
    if (_db.admin.isAdmin(userId)) return null;
    final now = _db.now().toUtc();
    final seen = _seenForced.putIfAbsent(userId, () => {});
    final open = [
      for (final f in _forced)
        if ((f['expires'] as DateTime).isAfter(now) && !seen.contains(f['id'])) f,
    ];
    if (open.isEmpty) return null;
    seen.addAll(open.map((f) => f['id'] as String));
    return {'id': open.last['id'], 'screen': open.last['screen']};
  }

  ApiResponse read(String userId, String id) {
    final problems = MockValidation.pathId(id);
    if (problems.isNotEmpty) return MockDatabase.validation(problems);
    final n = _items.where((n) => n['id'] == id && n['userId'] == userId).firstOrNull;
    if (n == null) {
      return const ApiResponse(404, {
        'error': {'code': 'notification_not_found', 'message': 'Notificação não encontrada.'},
      });
    }
    n['read'] = true;
    return const ApiResponse(204);
  }

  ApiResponse readAll(String userId) {
    for (final n in _items) {
      if (n['userId'] == userId) n['read'] = true;
    }
    return const ApiResponse(204);
  }
}
