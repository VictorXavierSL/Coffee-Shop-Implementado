import 'dart:convert';

import '../auth/session_service.dart';
import '../orders/order_routes.dart' show QueryFn;

/// Registro de ações do ADM (024 R5): só de acréscimo (trigger no banco). O antes e o depois são
/// montados pelo servidor e passam por [redact] antes de gravar.
abstract final class AuditLog {
  /// Campos que nunca entram no registro (FR-010).
  static const _secret = {'password', 'passwordhash', 'password_hash', 'token', 'number', 'cvv', 'remembertoken'};

  /// Tira os campos secretos, em qualquer nível.
  static Object? redact(Object? value) {
    if (value is Map) {
      return {
        for (final e in value.entries)
          if (!_secret.contains(e.key.toString().toLowerCase())) e.key.toString(): redact(e.value),
      };
    }
    if (value is List) return [for (final v in value) redact(v)];
    return value;
  }

  /// Grava uma linha. [q] pode ser a transação da própria ação (tudo ou nada).
  static Future<String> record(
    QueryFn q, {
    required String adminId,
    required String action,
    required String targetType,
    String? targetId,
    Object? before,
    Object? after,
    required DateTime now,
  }) async {
    final id = 'aud_${SessionService.randomToken(12).toLowerCase().replaceAll(RegExp(r'[^a-z0-9]'), '')}';
    await q('''
      INSERT INTO audit_log (id, admin_id, admin_username, action, target_type, target_id, before, after, created_at)
      SELECT @id, u.id, u.username, @action, @type, @target, CAST(@before AS JSONB), CAST(@after AS JSONB), @now
        FROM users u WHERE u.id = @admin''', {
      'id': id,
      'admin': adminId,
      'action': action,
      'type': targetType,
      'target': targetId,
      'before': before == null ? null : jsonEncode(redact(before)),
      'after': after == null ? null : jsonEncode(redact(after)),
      'now': now.toUtc(),
    });
    return id;
  }
}
