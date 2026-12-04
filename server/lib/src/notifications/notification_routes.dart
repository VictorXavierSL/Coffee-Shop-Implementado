import 'package:shelf/shelf.dart';

import '../app_context.dart';
import '../demo/demo_inter_screens.dart';
import '../http/auth.dart';
import '../http/responses.dart';
import '../validation/validator.dart';

/// Notificações do cliente (020): só as da própria conta (`user_id` do token em toda consulta),
/// últimos 30 dias, mais nova primeiro, 20 por vez com cursor.
class NotificationRoutes {
  NotificationRoutes(this.ctx);
  final AppContext ctx;

  static const retention = Duration(days: 30);
  static final _cursor = RegExp(r'^[0-9]{1,18}$');

  /// `GET /me/notifications?cursor=&limit=`.
  Future<Response> list(Request request) async {
    final query = request.url.queryParameters;
    final rawLimit = query['limit'];
    final limit = rawLimit == null ? 20 : int.tryParse(rawLimit);
    final cursor = query['cursor'];
    final problems = [
      if (limit == null || limit < 1 || limit > 20) Validator.field('limit', 'range'),
      if (cursor != null && !_cursor.hasMatch(cursor)) Validator.field('cursor', 'format'),
    ];
    if (problems.isNotEmpty) return validationError(problems);
    final since = ctx.now().toUtc().subtract(retention);
    final rows = await ctx.db.query('''
      SELECT id, type, title, body, link_screen, order_id, read_at IS NOT NULL, created_at, seq
        FROM notifications
       WHERE user_id = @user AND created_at > @since AND (@cursor::bigint IS NULL OR seq < @cursor::bigint)
       ORDER BY seq DESC LIMIT @take''', {
      'user': request.userId,
      'since': since,
      'cursor': cursor == null ? null : int.parse(cursor),
      'take': limit! + 1,
    });
    final more = rows.length > limit;
    final page = more ? rows.sublist(0, limit) : rows;
    return jsonOk({
      'items': [for (final r in page) _json(r)],
      'nextCursor': more ? '${page.last[8]}' : null,
    });
  }

  static Map<String, Object?> _json(List<Object?> r) => {
        'id': r[0],
        'type': r[1],
        'title': r[2],
        'body': r[3],
        'link': {'screen': r[4], 'orderId': r[5]},
        'read': r[6],
        'createdAt': utc(r[7] as DateTime),
      };

  /// `GET /me/notifications/unread-count`.
  Future<Response> unreadCount(Request request) async {
    final r = await ctx.db.query('''
      SELECT count(*)::int FROM notifications
       WHERE user_id = @user AND read_at IS NULL AND created_at > @since''',
        {'user': request.userId, 'since': ctx.now().toUtc().subtract(retention)});
    final forced = await DemoInterScreens(ctx).takeFor(request.userId);
    return jsonOk({'count': r.first[0], if (forced != null) 'demoInterScreen': forced});
  }

  /// `POST /me/notifications/{id}/read` (idempotente).
  Future<Response> read(Request request, String id) async {
    final problems = Validator.pathId(id);
    if (problems.isNotEmpty) return validationError(problems);
    final r = await ctx.db.query('''
      UPDATE notifications SET read_at = COALESCE(read_at, @now)
       WHERE id = @id AND user_id = @user RETURNING id''', {'id': id, 'user': request.userId, 'now': ctx.now().toUtc()});
    if (r.isEmpty) return apiError(404, 'notification_not_found', 'Notificação não encontrada.');
    return Response(204);
  }

  /// `POST /me/notifications/read-all`.
  Future<Response> readAll(Request request) async {
    await ctx.db.query('UPDATE notifications SET read_at = @now WHERE user_id = @user AND read_at IS NULL',
        {'user': request.userId, 'now': ctx.now().toUtc()});
    return Response(204);
  }
}
