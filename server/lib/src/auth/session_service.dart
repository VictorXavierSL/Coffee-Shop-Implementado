import 'dart:convert';
import 'dart:math';

import 'package:crypto/crypto.dart';

import '../db/database.dart';

/// Sessões: token aleatório de 32 bytes (base64url), guardado só como SHA-256, com validade.
class SessionService {
  SessionService(this._db, {required this.ttl, DateTime Function()? now})
      : now = now ?? DateTime.now;

  final Database _db;

  /// Validade da sessão (`SESSION_TTL_SECONDS`, padrão 24 h).
  final Duration ttl;

  /// Relógio injetável (testes de expiração).
  final DateTime Function() now;

  static final _random = Random.secure();

  static String hashToken(String token) => sha256.convert(utf8.encode(token)).toString();

  /// 32 bytes aleatórios em base64url, sem `=`.
  static String randomToken([int bytes = 32]) =>
      base64Url.encode(List<int>.generate(bytes, (_) => _random.nextInt(256))).replaceAll('=', '');

  /// Cria a sessão e devolve o token puro (só sai na resposta do login).
  Future<({String token, DateTime expiresAt})> create(String userId) async {
    final token = randomToken();
    final created = now().toUtc();
    final expiresAt = created.add(ttl);
    await _db.query(
      'INSERT INTO sessions (token_hash, user_id, created_at, expires_at) VALUES (@hash, @user, @created, @expires)',
      {'hash': hashToken(token), 'user': userId, 'created': created, 'expires': expiresAt},
    );
    // 026 R7: último acesso da conta (ficha do ADM).
    await _db.query('UPDATE users SET last_login_at = @now WHERE id = @user', {'user': userId, 'now': created});
    return (token: token, expiresAt: expiresAt);
  }

  /// Dono do token, se a sessão existe, não foi encerrada e não venceu.
  Future<String?> resolve(String token) async {
    final rows = await _db.query(
      'SELECT user_id FROM sessions WHERE token_hash = @hash AND revoked_at IS NULL AND expires_at > @now',
      {'hash': hashToken(token), 'now': now().toUtc()},
    );
    return rows.isEmpty ? null : rows.first[0] as String;
  }

  /// A sessão do hash ainda vale? (lembrete do aparelho, 005 R1).
  Future<bool> isActiveHash(String? tokenHash) async {
    if (tokenHash == null) return false;
    final rows = await _db.query(
      'SELECT 1 FROM sessions WHERE token_hash = @hash AND revoked_at IS NULL AND expires_at > @now',
      {'hash': tokenHash, 'now': now().toUtc()},
    );
    return rows.isNotEmpty;
  }

  Future<void> revoke(String token) => revokeHash(hashToken(token));

  Future<void> revokeHash(String? tokenHash) async {
    if (tokenHash == null) return;
    await _db.query(
      'UPDATE sessions SET revoked_at = @now WHERE token_hash = @hash AND revoked_at IS NULL',
      {'hash': tokenHash, 'now': now().toUtc()},
    );
  }

  /// Troca de senha (005 R7): encerra **todas** as sessões e lembretes da conta.
  Future<void> revokeAll(String userId) async {
    final at = now().toUtc();
    await _db.query('UPDATE sessions SET revoked_at = @now WHERE user_id = @user AND revoked_at IS NULL',
        {'user': userId, 'now': at});
    await _db.query('UPDATE remembered_devices SET revoked_at = @now WHERE user_id = @user AND revoked_at IS NULL',
        {'user': userId, 'now': at});
  }
}
