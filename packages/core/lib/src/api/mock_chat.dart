import '../models/models.dart';
import 'api_client.dart';
import 'mock_catalog.dart';
import 'mock_database.dart';

/// Chat da entrega (029) no simulador, com as mesmas regras do servidor
/// (`server/lib/src/chat/chat_routes.dart`): janela de "Saiu para entrega" até a porta, quem vê
/// (cliente do pedido, entregador da vez, ADM só lendo), sem duplicar pelo `clientMessageId`,
/// 10 por minuto, texto limpo e o aviso da 020 para o outro lado.
class MockChat {
  MockChat(this._db);
  final MockDatabase _db;

  static const maxLength = 250;
  static const perMinute = 10;
  static const quickReplies = ['Cheguei', 'Estou a 5 minutos', 'Não encontrei o endereço', 'Pode descer?'];
  static final _uuid = RegExp(r'^[0-9a-fA-F]{8}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{12}$');
  static final _control = RegExp(r'[\x00-\x09\x0B-\x1F\x7F-\x9F]');
  static final _invisible = RegExp(r'[\u{200B}\u{200E}\u{200F}\u{2060}\u{FEFF}\u{202A}-\u{202E}\u{2066}-\u{2069}]', unicode: true);

  final _messages = <Json>[];
  var _seq = 999;

  void reset() {
    _messages.clear();
    _seq = 999;
  }

  /// 021-B: mensagens do cliente excluído ficam como "Cliente removido".
  void forgetUser(String userId) {
    for (final m in _messages.where((m) => m['senderId'] == userId)) {
      m['senderId'] = null;
    }
  }

  static String state(String status) => switch (status) {
        'on_the_way' || 'at_door' => 'open',
        'delivered' || 'completed' || 'cancelled' || 'picked_up' => 'closed',
        _ => 'not_open',
      };

  static ApiResponse _notFound() => const ApiResponse(404, {
        'error': {'code': 'order_not_found', 'message': 'Pedido não encontrado.'},
      });
  static ApiResponse _error(int status, String code, String message) =>
      ApiResponse(status, {'error': {'code': code, 'message': message}});
  static Json _f(String field, String rule) => {'field': field, 'rule': rule};

  String? _name(String? userId) =>
      (_db.users.where((u) => u['id'] == userId).firstOrNull?['name'] as String?) ?? MockCatalog.reviewers[userId];

  static String _first(String? name) {
    final n = name?.trim();
    return n == null || n.isEmpty ? 'Cliente' : n.split(RegExp(r'\s+')).first;
  }

  Json? _order(String id, String userId, String role) {
    final o = _db.findOrder(id);
    if (o == null || o['deliveryType'] != 'deliver') return null;
    final ok = switch (role) {
      'customer' => o['userId'] == userId,
      'courier' => _db.couriers.courierOf(id) == userId && state(o['status'] as String) != 'closed',
      _ => true,
    };
    return ok ? o : null;
  }

  Json _json(Json m) => {
        'id': m['id'],
        'author': m['role'],
        'authorName': m['role'] == 'customer'
            ? (m['senderId'] == null ? 'Cliente removido' : _first(_name(m['senderId'] as String?)))
            : _first(m['senderName'] as String? ?? _name(m['senderId'] as String?)),
        'body': m['body'],
        'createdAt': m['createdAt'],
      };

  List<Json> _of(String orderId, {String? after}) {
    final afterSeq = after == null ? null : _messages.where((m) => m['id'] == after).firstOrNull?['seq'] as int? ?? 0;
    return [
      for (final m in _messages)
        if (m['orderId'] == orderId && (afterSeq == null || (m['seq'] as int) > afterSeq)) _json(m),
    ];
  }

  ApiResponse thread(String userId, String id, Map<String, String> query, {required String role}) {
    final after = query['after'];
    final problems = [
      if (after != null && !RegExp(r'^msg_[0-9]{1,18}$').hasMatch(after)) _f('after', 'format'),
      for (final k in query.keys)
        if (k != 'after') _f(k, 'unknown'),
    ];
    if (problems.isNotEmpty) return MockDatabase.validation(problems);
    final o = _order(id, userId, role);
    if (o == null) return _notFound();
    final courierId = _db.couriers.courierOf(id);
    return ApiResponse(200, {
      'orderId': id,
      'state': state(o['status'] as String),
      'peerName': role == 'courier' ? _first(_name(o['userId'] as String?)) : _first(_name(courierId)),
      'messages': _of(id, after: after),
      if (role == 'courier') 'quickReplies': quickReplies,
    });
  }

  ApiResponse send(String userId, String id, Json body, {required String role}) {
    final raw = body['body'], clientId = body['clientMessageId'];
    String? clean;
    var tooLong = false;
    if (raw is String) {
      clean = raw.replaceAll('\r\n', '\n').replaceAll(_control, '').replaceAll(_invisible, '').trim();
      if (clean.isEmpty) clean = null;
      tooLong = clean != null && clean.runes.length > maxLength;
    }
    final problems = [
      if (raw is! String && raw != null)
        _f('body', 'format')
      else if (clean == null)
        _f('body', 'required')
      else if (tooLong)
        _f('body', 'length'),
      if (clientId is! String || !_uuid.hasMatch(clientId)) _f('clientMessageId', 'format'),
      for (final k in body.keys)
        if (!const {'body', 'clientMessageId'}.contains(k)) _f(k, 'unknown'),
    ];
    if (problems.isNotEmpty) return MockDatabase.validation(problems);
    final o = _order(id, userId, role);
    if (o == null) return _notFound();
    final same = _messages
        .where((m) => m['orderId'] == id && m['role'] == role && m['clientId'] == (clientId as String).toLowerCase())
        .firstOrNull;
    if (same != null) return ApiResponse(201, _json(same));
    final s = state(o['status'] as String);
    if (s == 'not_open') return _error(409, 'chat_not_open', 'O chat abre quando o pedido sair para entrega.');
    if (s == 'closed') return _error(409, 'chat_closed', 'A conversa foi encerrada.');
    final now = _db.now().toUtc();
    final recent = _messages.where((m) => m['senderId'] == userId && now.difference(DateTime.parse(m['createdAt'] as String)) < const Duration(minutes: 1));
    if (recent.length >= perMinute) return _error(429, 'chat_rate_limited', 'Aguarde um pouco para enviar.');
    final seq = ++_seq;
    final m = <String, dynamic>{
      'id': 'msg_$seq',
      'seq': seq,
      'orderId': id,
      'senderId': userId,
      'senderName': role == 'courier' ? _name(userId) : null,
      'role': role,
      'body': clean,
      'clientId': (clientId as String).toLowerCase(),
      'createdAt': now.toIso8601String(),
    };
    _messages.add(m);
    final to = role == 'customer' ? _db.couriers.courierOf(id) : o['userId'] as String?;
    if (to != null) _db.notifications.chat(to, id, fromCustomer: role == 'customer');
    return ApiResponse(201, _json(m));
  }

  ApiResponse adminList(Map<String, String> query) {
    String? text(String k) {
      final v = query[k]?.trim();
      return v == null || v.isEmpty ? null : v;
    }

    final courier = text('courier'), order = text('order'), username = text('username');
    final problems = [
      for (final (k, v) in [('courier', courier), ('username', username)])
        if (v != null && (v.length > 40 || _control.hasMatch(v))) _f(k, 'format'),
      if (order != null && !RegExp(r'^[0-9]{1,12}$').hasMatch(order)) _f('order', 'format'),
      for (final k in query.keys)
        if (!const {'courier', 'order', 'username', 'cursor'}.contains(k)) _f(k, 'unknown'),
    ];
    if (problems.isNotEmpty) return MockDatabase.validation(problems);
    final ids = {for (final m in _messages) m['orderId'] as String};
    final items = <Json>[];
    for (final id in ids) {
      final o = _db.findOrder(id);
      if (o == null) continue;
      final courierName = _name(_db.couriers.courierOf(id));
      final user = _db.users.where((u) => u['id'] == o['userId']).firstOrNull;
      bool has(String? v, String? needle) => needle == null || (v ?? '').toLowerCase().contains(needle.toLowerCase());
      if (!has(courierName, courier)) continue;
      if (order != null && id != 'ord_$order') continue;
      if (!has(user?['username'] as String?, username?.replaceFirst(RegExp('^@'), ''))) continue;
      final mine = _messages.where((m) => m['orderId'] == id).toList();
      items.add({
        'orderId': id,
        'number': id.replaceFirst('ord_', ''),
        'courierName': courierName,
        'customerUsername': user?['username'],
        'date': mine.last['createdAt'],
        'messageCount': mine.length,
        'state': state(o['status'] as String),
      });
    }
    items.sort((a, b) => (b['date'] as String).compareTo(a['date'] as String));
    return ApiResponse(200, {'items': items.take(20).toList(), 'nextCursor': null});
  }

  ApiResponse adminThread(String adminId, String id) {
    final o = _order(id, adminId, 'admin');
    if (o == null) return _notFound();
    _db.admin.record(adminId, 'chat.read', 'order', targetId: id);
    return ApiResponse(200, {
      'orderId': id,
      'state': state(o['status'] as String),
      'peerName': _first(_name(_db.couriers.courierOf(id))),
      'messages': _of(id),
    });
  }
}
