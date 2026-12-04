import 'package:postgres/postgres.dart' show Sql, TxSession;
import 'package:shelf/shelf.dart';

import '../app_context.dart';
import '../http/auth.dart';
import '../http/body_limit.dart';
import '../http/responses.dart';
import '../orders/order_routes.dart' show QueryFn;
import '../validation/validator.dart';
import 'admin_guard.dart';
import 'admin_text.dart';
import 'audit_log.dart';

/// Taxas pelo Painel de ADM (025 US3, R5): entrega pela distância (base até a distância base,
/// valor por km e teto) e cancelamento depois do preparo (0–50 %). Mudar pede a senha **a cada**
/// salvamento (`X-Admin-Password`, 024 A-1). A cotação nova lê os valores de `settings`; o pedido
/// já guarda os seus.
class FeeAdminRoutes {
  FeeAdminRoutes(this.ctx, this.guard);
  final AppContext ctx;
  final AdminGuard guard;

  static const _keys = {
    'deliveryBase': 'delivery_fee_base',
    'deliveryBaseKm': 'delivery_fee_base_km',
    'deliveryPerKm': 'delivery_fee_per_km',
    'deliveryMax': 'delivery_fee_max',
    'cancellationPercent': 'cancellation_fee_percent',
  };

  static QueryFn _txq(TxSession tx) => (sql, [params = const {}]) => tx.execute(Sql.named(sql), parameters: params);

  Future<Map<String, Object?>> _fees(QueryFn q) async {
    final r = await q('SELECT key, value FROM settings WHERE key = ANY(@keys)', {'keys': _keys.values.toList()});
    final s = {for (final row in r) row[0] as String: row[1] as String};
    double v(String key, double fallback) => double.tryParse(s[key] ?? '') ?? fallback;
    final last = await q('''
      SELECT admin_username, created_at FROM audit_log WHERE action = 'fees.update'
       ORDER BY created_at DESC LIMIT 1''');
    return {
      'deliveryBase': v('delivery_fee_base', 5),
      'deliveryBaseKm': v('delivery_fee_base_km', 3),
      'deliveryPerKm': v('delivery_fee_per_km', 1),
      'deliveryMax': v('delivery_fee_max', 15),
      'cancellationPercent': v('cancellation_fee_percent', 10),
      'updatedBy': last.isEmpty ? null : last.first[0],
      'updatedAt': last.isEmpty ? null : utc(last.first[1] as DateTime),
    };
  }

  Future<Response> fees(Request request) async =>
      jsonOk(await _fees((sql, [p = const {}]) => ctx.db.query(sql, p)));

  /// `PUT /admin/fees` ★ — os cinco valores; base maior que o teto → `400`.
  Future<Response> update(Request request) async {
    final denied = await guard.reauth(request);
    if (denied != null) return denied;
    final parsed = jsonBody(request);
    if (parsed.error != null) return parsed.error!;
    final b = parsed.json!;
    final base = AdminText.cents(b['deliveryBase'], min: 0, max: 10000);
    final perKm = AdminText.cents(b['deliveryPerKm'], min: 0, max: 5000);
    final max = AdminText.cents(b['deliveryMax'], min: 0, max: 20000);
    final km = b['deliveryBaseKm'];
    final percent = b['cancellationPercent'];
    final problems = [
      if (base == null) Validator.field('deliveryBase', 'range'),
      if (perKm == null) Validator.field('deliveryPerKm', 'range'),
      if (max == null) Validator.field('deliveryMax', 'range'),
      if (km is! num || km < 0 || km > 20) Validator.field('deliveryBaseKm', 'range'),
      if (percent is! num || percent < 0 || percent > 50) Validator.field('cancellationPercent', 'range'),
      if (base != null && max != null && base > max) Validator.field('deliveryMax', 'below_base'),
      for (final k in b.keys)
        if (!_keys.containsKey(k)) Validator.field(k, 'unknown'),
    ];
    if (problems.isNotEmpty) return validationError(problems);
    String money(int cents) => (cents / 100).toStringAsFixed(2);
    String plain(num v) => v == v.roundToDouble() ? v.toInt().toString() : v.toString();
    final values = {
      'delivery_fee_base': money(base!),
      'delivery_fee_base_km': plain(km as num),
      'delivery_fee_per_km': money(perKm!),
      'delivery_fee_max': money(max!),
      'cancellation_fee_percent': plain(percent as num),
    };
    final after = await ctx.db.transaction<Map<String, Object?>>((tx) async {
      final q = _txq(tx);
      final before = await _fees(q);
      for (final e in values.entries) {
        await q('''
          INSERT INTO settings (key, value) VALUES (@k, @v)
          ON CONFLICT (key) DO UPDATE SET value = EXCLUDED.value''', {'k': e.key, 'v': e.value});
      }
      final changed = {for (final k in _keys.keys) k: (await _fees(q))[k]};
      await AuditLog.record(q,
          adminId: request.userId,
          action: 'fees.update',
          targetType: 'settings',
          targetId: 'fees',
          before: {for (final k in _keys.keys) k: before[k]},
          after: changed,
          now: ctx.now());
      return _fees(q);
    });
    return jsonOk(after);
  }
}
