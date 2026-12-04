import 'package:postgres/postgres.dart' show Sql, TxSession;
import 'package:shelf/shelf.dart';

import '../admin/audit_log.dart';
import '../app_context.dart';
import '../http/auth.dart';
import '../http/body_limit.dart';
import '../http/responses.dart';
import '../orders/order_history.dart';
import '../orders/order_routes.dart';
import '../validation/text_rules.dart';
import '../validation/validator.dart';

/// Chat da entrega (029): um por pedido de entrega, escrito só de "Saiu para entrega" até a porta
/// (R3). Quem vê: o cliente do pedido, o entregador da vez (enquanto não encerra) e o ADM, só pela
/// leitura auditada. Outros → `404` (não revela que existe).
class ChatRoutes {
  ChatRoutes(this.ctx);
  final AppContext ctx;

  static const maxLength = 250;
  static const perMinute = 10;

  /// Guarda de 6 meses depois do encerramento (R7).
  static const keep = Duration(days: 183);

  static const quickReplies = ['Cheguei', 'Estou a 5 minutos', 'Não encontrei o endereço', 'Pode descer?'];

  static final _uuid = RegExp(r'^[0-9a-fA-F]{8}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{12}$');

  static QueryFn _txq(TxSession tx) => (sql, [params = const {}]) => tx.execute(Sql.named(sql), parameters: params);

  static Response _notFound() => apiError(404, 'order_not_found', 'Pedido não encontrado.');

  /// `not_open` antes de sair, `open` na rua e na porta, `closed` depois.
  static String state(String status) => switch (status) {
        'on_the_way' || 'at_door' => 'open',
        'delivered' || 'completed' || 'cancelled' || 'picked_up' => 'closed',
        _ => 'not_open',
      };

  static String _firstName(String? name) {
    final n = name?.trim();
    return n == null || n.isEmpty ? 'Cliente' : n.split(RegExp(r'\s+')).first;
  }

  /// Pedido visto por [userId] no papel [role]; `null` = não pode ver.
  static Future<Map<String, dynamic>?> _order(QueryFn q, String id, String userId, String role) async {
    if (Validator.pathId(id).isNotEmpty) return null;
    final r = await q('''
      SELECT o.id, o.status, o.delivery_type, o.user_id, o.courier_id, u.name AS customer, c.name AS courier
        FROM orders o LEFT JOIN users u ON u.id = o.user_id LEFT JOIN users c ON c.id = o.courier_id
       WHERE o.id = @id''', {'id': id});
    if (r.isEmpty) return null;
    final o = r.first.toColumnMap();
    if (o['delivery_type'] != 'deliver') return null;
    final allowed = switch (role) {
      'customer' => o['user_id'] == userId,
      'courier' => o['courier_id'] == userId && state(o['status'] as String) != 'closed',
      _ => true, // admin
    };
    return allowed ? o : null;
  }

  /// Mensagens depois de [after] (id), mais antigas primeiro.
  static Future<List<Map<String, Object?>>> messages(QueryFn q, String orderId, {String? after}) async {
    final r = await q('''
      SELECT m.id, m.sender_role, m.sender_id, m.sender_name, u.name, m.body, m.created_at
        FROM chat_messages m LEFT JOIN users u ON u.id = m.sender_id
       WHERE m.order_id = @id
         AND (@after::text IS NULL OR m.seq > COALESCE((SELECT seq FROM chat_messages WHERE id = @after::text), 0))
       ORDER BY m.seq''', {'id': orderId, 'after': after});
    return [
      for (final m in r)
        {
          'id': m[0],
          'author': m[1],
          'authorName': m[1] == 'customer'
              ? (m[2] == null ? 'Cliente removido' : _firstName(m[4] as String?))
              : _firstName((m[3] as String?) ?? (m[4] as String?)),
          'body': m[5],
          'createdAt': utc(m[6] as DateTime),
        },
    ];
  }

  Future<Response> _thread(Request request, String id, String role) async {
    final after = request.url.queryParameters['after'];
    final problems = [
      if (after != null && !RegExp(r'^msg_[0-9]{1,18}$').hasMatch(after)) Validator.field('after', 'format'),
      for (final k in request.url.queryParameters.keys)
        if (k != 'after') Validator.field(k, 'unknown'),
    ];
    if (problems.isNotEmpty) return validationError(problems);
    final o = await _order(ctx.db.query, id, request.userId, role);
    if (o == null) return _notFound();
    return jsonOk({
      'orderId': id,
      'state': state(o['status'] as String),
      'peerName': role == 'courier' ? _firstName(o['customer'] as String?) : _firstName(o['courier'] as String?),
      'messages': await messages(ctx.db.query, id, after: after),
      if (role == 'courier') 'quickReplies': quickReplies,
    });
  }

  Future<Response> _send(Request request, String id, String role) async {
    final parsed = jsonBody(request);
    if (parsed.error != null) return parsed.error!;
    final b = parsed.json!;
    final clean = TextRules.reviewComment(b['body'], max: maxLength);
    final clientId = b['clientMessageId'];
    final problems = [
      if (b['body'] == null || (clean.value == null && clean.problem == null))
        Validator.field('body', 'required')
      else if (clean.problem != null)
        Validator.field('body', clean.problem == 'type' ? 'format' : 'length'),
      if (clientId is! String || !_uuid.hasMatch(clientId)) Validator.field('clientMessageId', 'format'),
      for (final k in b.keys)
        if (!const {'body', 'clientMessageId'}.contains(k)) Validator.field(k, 'unknown'),
    ];
    if (problems.isNotEmpty) return validationError(problems);
    final me = request.userId;
    final now = ctx.now().toUtc();
    final outcome = await ctx.db.transaction<Object>((tx) async {
      final q = _txq(tx);
      final o = await _order(q, id, me, role);
      if (o == null) return 'not_found';
      await q('SELECT id FROM orders WHERE id = @id FOR UPDATE', {'id': id});
      final same = await q('''
        SELECT id FROM chat_messages WHERE order_id = @id AND sender_role = @role AND client_message_id = @c::uuid''',
          {'id': id, 'role': role, 'c': clientId});
      if (same.isNotEmpty) return (await messages(q, id)).firstWhere((m) => m['id'] == same.first[0]);
      final s = state(o['status'] as String);
      if (s == 'not_open') return 'not_open';
      if (s == 'closed') return 'closed';
      final recent = await q('''
        SELECT count(*)::int FROM chat_messages WHERE sender_id = @me AND created_at > @since''',
          {'me': me, 'since': now.subtract(const Duration(minutes: 1))});
      if ((recent.first[0] as int) >= perMinute) return 'limited';
      final seq = (await q("SELECT nextval('chat_message_seq')")).first[0] as int;
      await q('''
        INSERT INTO chat_messages (id, seq, order_id, sender_id, sender_role, sender_name, body, client_message_id, created_at)
        VALUES (@mid, @seq, @id, @me, @role, @name, @body, @c::uuid, @now)''', {
        'mid': 'msg_$seq',
        'seq': seq,
        'id': id,
        'me': me,
        'role': role,
        'name': role == 'courier' ? o['courier'] : null,
        'body': clean.value,
        'c': clientId,
        'now': now,
      });
      await _notify(q, id, role == 'customer' ? o['courier_id'] as String? : o['user_id'] as String?, role, now);
      return (await messages(q, id)).last;
    });
    return switch (outcome) {
      'not_found' => _notFound(),
      'not_open' => apiError(409, 'chat_not_open', 'O chat abre quando o pedido sair para entrega.'),
      'closed' => apiError(409, 'chat_closed', 'A conversa foi encerrada.'),
      'limited' => apiError(429, 'chat_rate_limited', 'Aguarde um pouco para enviar.'),
      final Map<String, Object?> m => jsonCreated(m),
      _ => _notFound(),
    };
  }

  /// Aviso da 020 para o outro lado: um por conversa até ser lido (R6). Sem o texto da mensagem.
  static Future<void> _notify(QueryFn q, String orderId, String? to, String fromRole, DateTime now) async {
    if (to == null) return;
    final open = await q('''
      SELECT 1 FROM notifications WHERE user_id = @u AND order_id = @o AND type = 'chat_message' AND read_at IS NULL''',
        {'u': to, 'o': orderId});
    if (open.isNotEmpty) return;
    final number = orderId.startsWith('ord_') ? orderId.substring(4) : orderId;
    await q('''
      WITH s AS (SELECT nextval('notification_seq') AS n)
      INSERT INTO notifications (id, seq, user_id, type, order_id, title, body, link_screen, created_at)
      SELECT 'ntf_' || s.n, s.n, @u, 'chat_message', @o, @title, @body, 'chat', @now FROM s''', {
      'u': to,
      'o': orderId,
      'title': fromRole == 'customer' ? 'Nova mensagem do cliente' : 'Nova mensagem do entregador',
      'body': 'Pedido $number.',
      'now': now,
    });
  }

  // ------------------------------------------------------------------ rotas

  Future<Response> customerThread(Request r, String id) => _thread(r, id, 'customer');
  Future<Response> customerSend(Request r, String id) => _send(r, id, 'customer');
  Future<Response> courierThread(Request r, String id) => _thread(r, id, 'courier');
  Future<Response> courierSend(Request r, String id) => _send(r, id, 'courier');

  /// `GET /admin/chats?courier&order&username&cursor`: pedidos com mensagens, mais novo primeiro.
  Future<Response> adminList(Request request) async {
    final q = request.url.queryParameters;
    final cursor = q['cursor'] == null ? null : OrderHistoryRoutes.decodeCursor(q['cursor']!);
    String? text(String k) {
      final v = q[k]?.trim();
      return v == null || v.isEmpty ? null : v;
    }

    final courier = text('courier'), order = text('order'), username = text('username');
    final problems = [
      for (final (k, v) in [('courier', courier), ('username', username)])
        if (v != null && (v.length > 40 || Validator.hasControl(v))) Validator.field(k, 'format'),
      if (order != null && !RegExp(r'^[0-9]{1,12}$').hasMatch(order)) Validator.field('order', 'format'),
      if (q['cursor'] != null && cursor == null) Validator.field('cursor', 'format'),
      for (final k in q.keys)
        if (!const {'courier', 'order', 'username', 'cursor'}.contains(k)) Validator.field(k, 'unknown'),
    ];
    if (problems.isNotEmpty) return validationError(problems);
    String like(String v) => '%${v.replaceAll(r'\', r'\\').replaceAll('%', r'\%').replaceAll('_', r'\_')}%';
    final r = await ctx.db.query(r'''
      SELECT o.id, o.status, c.name, u.username, max(m.created_at) AS last_at, count(m.id)::int
        FROM orders o
        JOIN chat_messages m ON m.order_id = o.id
        LEFT JOIN users c ON c.id = o.courier_id
        LEFT JOIN users u ON u.id = o.user_id
       WHERE (@courier::text IS NULL OR c.name ILIKE @courier::text ESCAPE '\' OR c.username ILIKE @courier::text ESCAPE '\')
         AND (@order::text IS NULL OR o.id = 'ord_' || @order::text)
         AND (@username::text IS NULL OR u.username ILIKE @username::text ESCAPE '\')
       GROUP BY o.id, o.status, c.name, u.username
      HAVING (@at::timestamptz IS NULL OR (max(m.created_at), o.id) < (@at::timestamptz, @cid::text))
       ORDER BY last_at DESC, o.id DESC
       LIMIT 21''', {
      'courier': courier == null ? null : like(courier),
      'order': order,
      'username': username == null ? null : like(username.replaceFirst(RegExp('^@'), '')),
      'at': cursor?.at,
      'cid': cursor?.id ?? '',
    });
    final items = r.take(20).toList();
    return jsonOk({
      'items': [
        for (final o in items)
          {
            'orderId': o[0],
            'number': (o[0] as String).replaceFirst('ord_', ''),
            'courierName': o[2],
            'customerUsername': o[3],
            'date': utc(o[4] as DateTime),
            'messageCount': o[5],
            'state': state(o[1] as String),
          },
      ],
      'nextCursor': r.length > 20 ? OrderHistoryRoutes.encodeCursor(items.last[4] as DateTime, items.last[0] as String) : null,
    });
  }

  /// `GET /admin/chats/{orderId}`: só leitura; cada leitura vai ao registro ("Chat lido").
  Future<Response> adminThread(Request request, String id) async {
    final o = await _order(ctx.db.query, id, request.userId, 'admin');
    if (o == null) return _notFound();
    await AuditLog.record(ctx.db.query,
        adminId: request.userId, action: 'chat.read', targetType: 'order', targetId: id, now: ctx.now());
    return jsonOk({
      'orderId': id,
      'state': state(o['status'] as String),
      'peerName': _firstName(o['courier'] as String?),
      'messages': await messages(ctx.db.query, id),
    });
  }

  /// Varredura (R7): apaga as conversas encerradas há mais de 6 meses.
  static Future<void> sweep(QueryFn q, DateTime now) => q('''
        DELETE FROM chat_messages m USING orders o
         WHERE o.id = m.order_id AND o.closed_at IS NOT NULL AND o.closed_at < @limit''',
      {'limit': now.subtract(keep)});
}
