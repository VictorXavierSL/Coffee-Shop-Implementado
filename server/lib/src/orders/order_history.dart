import 'dart:convert';

import 'package:shelf/shelf.dart';

import '../app_context.dart';
import '../http/auth.dart';
import '../http/responses.dart';
import '../validation/validator.dart';

/// Histórico de compras do perfil (010, `GET /me/orders`): mais novo primeiro, cursor opaco
/// `created_at|id` (não repete nem pula quando um pedido novo entra durante a rolagem).
class OrderHistoryRoutes {
  OrderHistoryRoutes(this.ctx);

  final AppContext ctx;

  static const defaultLimit = 10;

  Future<Response> list(Request request) async {
    final q = request.url.queryParameters;
    final problems = <Map<String, String>>[];
    var limit = defaultLimit;
    if (q['limit'] != null) {
      final l = int.tryParse(q['limit']!);
      if (l == null || l < 1 || l > 20) {
        problems.add(Validator.field('limit', 'range'));
      } else {
        limit = l;
      }
    }
    final cursor = q['cursor'] == null ? null : decodeCursor(q['cursor']!);
    if (q['cursor'] != null && cursor == null) problems.add(Validator.field('cursor', 'format'));
    problems.addAll([
      for (final k in q.keys)
        if (k != 'limit' && k != 'cursor') Validator.field(k, 'unknown'),
    ]);
    if (problems.isNotEmpty) return validationError(problems);

    final rows = await ctx.db.query('''
      SELECT o.id, o.status, o.payment_method, o.created_at, (o.total * 100)::int AS total,
             pa.card_last4,
             (SELECT count(*) FROM order_items i WHERE i.order_id = o.id)::int AS lines,
             (SELECT i.name || ' ' || i.size || ' ×' || i.quantity FROM order_items i
               WHERE i.order_id = o.id ORDER BY i.line LIMIT 1) AS first_item,
             (SELECT COALESCE(sum(i.quantity), 0) FROM order_items i WHERE i.order_id = o.id)::int AS item_count
        FROM orders o LEFT JOIN payment_attempts pa ON pa.id = o.payment_attempt_id
       WHERE o.user_id = @user
         AND (@at::timestamptz IS NULL OR (o.created_at, o.id) < (@at::timestamptz, @cid::text))
       ORDER BY o.created_at DESC, o.id DESC
       LIMIT @lim''', {
      'user': request.userId,
      'at': cursor?.at,
      'cid': cursor?.id ?? '',
      'lim': limit + 1,
    });
    final page = rows.take(limit).map((r) => r.toColumnMap()).toList();
    final last = page.isEmpty ? null : page.last;
    return jsonOk({
      'items': [for (final o in page) summaryJson(o)],
      'nextCursor': rows.length > limit && last != null
          ? encodeCursor(last['created_at'] as DateTime, last['id'] as String)
          : null,
    });
  }

  /// Um pedido no histórico. `itemsSummary`: "Caffe Mocha M ×2 + 1 item" (spec 010, US3).
  static Map<String, Object?> summaryJson(Map<String, dynamic> o) {
    final lines = o['lines'] as int;
    final first = (o['first_item'] as String?) ?? '';
    final more = lines - 1;
    final id = o['id'] as String;
    return {
      'id': id,
      'number': id.startsWith('ord_') ? id.substring(4) : id,
      'createdAt': utc(o['created_at'] as DateTime),
      'status': o['status'],
      'itemsSummary': more <= 0 ? first : '$first + $more ${more == 1 ? 'item' : 'itens'}',
      'itemCount': o['item_count'],
      'total': money(o['total'] as int),
      'paymentMethod': o['payment_method'],
      'cardLast4': o['payment_method'] == 'pix' ? null : o['card_last4'],
    };
  }

  static String encodeCursor(DateTime at, String id) =>
      base64Url.encode(utf8.encode('${at.toUtc().microsecondsSinceEpoch}|$id')).replaceAll('=', '');

  static ({DateTime at, String id})? decodeCursor(String raw) {
    if (raw.length > 120) return null;
    try {
      final text = utf8.decode(base64Url.decode(base64Url.normalize(raw)));
      final parts = text.split('|');
      if (parts.length != 2 || !Validator.id.hasMatch(parts[1])) return null;
      final micros = int.parse(parts[0]);
      return (at: DateTime.fromMicrosecondsSinceEpoch(micros, isUtc: true), id: parts[1]);
    } on FormatException {
      return null;
    }
  }
}
