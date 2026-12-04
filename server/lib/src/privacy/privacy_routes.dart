import 'dart:convert';

import 'package:postgres/postgres.dart' show Result, Sql;
import 'package:shelf/shelf.dart';

import '../app_context.dart';
import '../auth/profile_routes.dart';
import '../http/auth.dart';
import '../http/body_limit.dart';
import '../http/responses.dart';
import '../orders/order_status.dart';
import '../validation/validator.dart';

/// 021-B (contrato 1.5.0): baixar meus dados e excluir a conta. Consultas parametrizadas; o
/// arquivo nunca leva hash de senha, tokens, número de cartão nem CVV (eles nem são gravados).
class PrivacyRoutes {
  PrivacyRoutes(this.ctx, this.profile);
  final AppContext ctx;
  final ProfileRoutes profile;

  static const exportWindow = Duration(hours: 1);
  static const deletes = [
    'perfil, foto e nome de usuário',
    'endereço',
    'cartões salvos',
    'favoritos',
    'notificações',
    'cupons da conta',
    'sessões e aparelhos lembrados',
  ];
  static const keeps = ['pedidos e notas fiscais, sem o seu nome', 'avaliações, como "Cliente"'];

  /// `POST /me/data-export`.
  Future<Response> export(Request request) async {
    final parsed = jsonBody(request);
    if (parsed.error != null) return parsed.error!;
    final userId = request.userId;
    final reauth = await _reauth(userId, parsed.json!);
    if (reauth != null) return reauth;
    final now = ctx.now().toUtc();
    final last = await ctx.db.query(
        'SELECT 1 FROM data_exports WHERE user_id = @u AND created_at > @since LIMIT 1',
        {'u': userId, 'since': now.subtract(exportWindow)});
    if (last.isNotEmpty) {
      return apiError(429, 'export_too_soon', 'Você já baixou seus dados há pouco. Tente de novo em alguns minutos.');
    }
    final data = <String, Object?>{'geradoEm': now.toIso8601String()};
    Future<Object?> one(String sql) async {
      final r = await ctx.db.query(sql, {'u': userId});
      return r.isEmpty || r.first[0] == null ? null : jsonDecode(r.first[0] as String);
    }

    data['perfil'] = await one('''
      SELECT row_to_json(t)::text FROM (SELECT id, name AS nome, username AS usuario, email, provider AS provedor,
             member_since AS "clienteDesde", (avatar_id IS NOT NULL) AS "temFoto" FROM users WHERE id = @u) t''');
    data['endereco'] = await one('''
      SELECT row_to_json(t)::text FROM (SELECT cep, street AS rua, district AS setor, block AS quadra, lot AS lote,
             complement AS complemento, reference AS referencia, city AS cidade, state AS estado
        FROM addresses WHERE user_id = @u) t''');
    Future<Object?> list(String sql) async => (await one('SELECT COALESCE(json_agg(t), \'[]\')::text FROM ($sql) t')) ?? [];
    data['cartoes'] = await list('''SELECT brand AS bandeira, last4 AS "ultimos4", holder_name AS nome,
        expiry_month AS "mesValidade", expiry_year AS "anoValidade" FROM saved_cards WHERE user_id = @u ORDER BY created_at''');
    data['pedidos'] = await list('''SELECT o.id, o.status, o.payment_method AS pagamento, o.total, o.created_at AS "feitoEm",
        (SELECT COALESCE(json_agg(json_build_object('cafe', i.name, 'tamanho', i.size, 'quantidade', i.quantity) ORDER BY i.line), '[]')
           FROM order_items i WHERE i.order_id = o.id) AS itens
        FROM orders o WHERE o.user_id = @u ORDER BY o.created_at DESC''');
    data['pagamentos'] = await list('''SELECT pa.order_id AS pedido, pa.method AS forma, pa.amount AS valor, pa.status,
        pa.card_brand AS bandeira, pa.card_last4 AS "ultimos4", pa.created_at AS "criadoEm"
        FROM payment_attempts pa JOIN orders o ON o.id = pa.order_id WHERE o.user_id = @u ORDER BY pa.created_at''');
    data['avaliacoes'] = await list('''SELECT product_id AS cafe, rating AS nota, comment AS comentario, created_at AS "feitaEm"
        FROM product_reviews WHERE user_id = @u ORDER BY created_at''');
    data['favoritos'] = await list('SELECT product_id AS cafe, created_at AS "salvoEm" FROM favorites WHERE user_id = @u ORDER BY seq');
    data['notificacoes'] = await list('''SELECT title AS titulo, body AS texto, created_at AS "criadaEm", read_at AS "lidaEm"
        FROM notifications WHERE user_id = @u ORDER BY created_at DESC''');
    data['cupons'] = await list('''SELECT c.code AS codigo, ac.status, ac.uses AS usos, ac.expires_at AS "validoAte"
        FROM account_coupons ac JOIN coupons c ON c.id = ac.coupon_id WHERE ac.user_id = @u ORDER BY ac.created_at''');
    data['aceites'] = await list('''SELECT terms_version AS "versaoTermos", privacy_version AS "versaoPolitica",
        accepted_at AS "aceitoEm", origin AS origem FROM legal_acceptances WHERE user_id = @u ORDER BY accepted_at''');
    await ctx.db.query('INSERT INTO data_exports (user_id, created_at) VALUES (@u, @now)', {'u': userId, 'now': now});
    final day = now.toIso8601String().substring(0, 10);
    return Response.ok(
      const JsonEncoder.withIndent('  ').convert(safeForSpreadsheets(data)),
      headers: {
        'content-type': 'application/json; charset=utf-8',
        'content-disposition': 'attachment; filename="meus-dados-$day.json"',
        'cache-control': 'no-store',
      },
    );
  }

  /// `GET /me/deletion`.
  Future<Response> preview(Request request) async {
    final userId = request.userId;
    final state = await _state(ctx.db.query, userId);
    return jsonOk({
      'deletes': deletes,
      'keeps': keeps,
      'orderInProgress': state.inProgress,
      'refundAvailable': state.refundCents == 0 ? null : state.refundCents / 100,
      'confirmWith': state.hasPassword ? 'password' : 'word',
    });
  }

  /// `POST /me/delete`: tudo ou nada; as sessões e lembretes saem junto (cascata).
  Future<Response> delete(Request request) async {
    final parsed = jsonBody(request);
    if (parsed.error != null) return parsed.error!;
    final body = parsed.json!;
    final userId = request.userId;
    final accept = body['acceptRefundLoss'];
    if (accept != null && accept is! bool) return validationError([Validator.field('acceptRefundLoss', 'invalid')]);
    final hash = await ctx.db.query('SELECT password_hash FROM users WHERE id = @u', {'u': userId});
    if (hash.first[0] == null) {
      final word = body['word'];
      if (word is! String || word.trim() != 'EXCLUIR') return validationError([Validator.field('word', 'invalid')]);
    } else {
      final bad = await profile.checkPassword(userId, body['password'], 'password');
      if (bad != null) return bad;
    }
    final outcome = await ctx.db.transaction<Object>((tx) async {
      Future<Result> q(String sql, [Map<String, Object?> p = const {}]) => tx.execute(Sql.named(sql), parameters: p);
      await q('SELECT 1 FROM users WHERE id = @u FOR UPDATE', {'u': userId});
      final state = await _state(q, userId);
      if (state.inProgress) {
        return apiError(409, 'order_in_progress',
            'Você tem um pedido em andamento. Espere a entrega ou cancele o pedido antes de excluir a conta.');
      }
      if (state.refundCents > 0 && accept != true) {
        return apiError(409, 'refund_not_accepted',
            'Você tem um reembolso disponível. Solicite o reembolso ou confirme que abre mão dele.');
      }
      if (state.role == 'adm') {
        final admins = await q("SELECT count(*)::int FROM users WHERE role = 'adm'");
        if ((admins.first[0] as int) <= 1) {
          return apiError(409, 'last_admin', 'Esta é a única conta de administrador. Crie outra antes de excluir.');
        }
      }
      await q('DELETE FROM users WHERE id = @u', {'u': userId});
      await q('INSERT INTO account_deletions (id, deleted_at) VALUES (@id, @now)',
          {'id': 'del_${DateTime.now().microsecondsSinceEpoch}', 'now': ctx.now().toUtc()});
      return true;
    });
    return outcome is Response ? outcome : Response(204);
  }

  Future<Response?> _reauth(String userId, Map<String, Object?> body) async {
    final r = await ctx.db.query('SELECT password_hash FROM users WHERE id = @u', {'u': userId});
    if (r.first[0] == null) {
      final grant = body['grant'];
      // Autorização simulada do provedor (005): qualquer texto não vazio do botão do Google/Apple.
      if (grant is! String || grant.trim().isEmpty || grant.length > 200) {
        return validationError([Validator.field('grant', 'invalid')]);
      }
      return null;
    }
    return profile.checkPassword(userId, body['password'], 'password');
  }

  Future<({bool inProgress, int refundCents, bool hasPassword, String role})> _state(
      Future<dynamic> Function(String, [Map<String, Object?>]) q, String userId) async {
    final done = [...OrderStatusMachine.closed, 'not_paid'];
    final user = await q('SELECT password_hash IS NOT NULL, role FROM users WHERE id = @u', {'u': userId});
    final open = await q('SELECT count(*)::int FROM orders WHERE user_id = @u AND NOT (status = ANY(@done))',
        {'u': userId, 'done': done});
    final refund = await q('''
      SELECT COALESCE(sum(r.amount * 100), 0)::int FROM refunds r
        JOIN payment_attempts pa ON pa.id = r.attempt_id JOIN orders o ON o.id = pa.order_id
       WHERE o.user_id = @u AND r.kind = 'cancellation' AND r.status = 'available' ''', {'u': userId});
    return (
      inProgress: (open.first[0] as int) > 0,
      refundCents: refund.first[0] as int,
      hasPassword: user.first[0] as bool,
      role: user.first[1] as String,
    );
  }
}

/// Texto que começa com `=`, `+` ou `@` ganha um apóstrofo (planilhas não executam como fórmula).
Object? safeForSpreadsheets(Object? value) => switch (value) {
      String s when s.isNotEmpty && '=+@'.contains(s[0]) => "'$s",
      Map m => {for (final e in m.entries) e.key: safeForSpreadsheets(e.value)},
      List l => [for (final v in l) safeForSpreadsheets(v)],
      _ => value,
    };
