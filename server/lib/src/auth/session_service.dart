import 'dart:convert';
import 'dart:math';

import 'package:crypto/crypto.dart';

import '../db/database.dart';

/// Sessões: token aleatório de 32 bytes (base64url), guardado só como SHA-256, com validade.
class SessionService {
  SessionService(this._db, {required this.ttl, DateTime Function()? now})
      : now = now ?? DateTime.now;

  final Database _db;
  final Duration ttl;

  /// Relógio injetável (testes de expiração).
  final DateTime Function() now;

  final _random = Random.secure();

  static String hashToken(String token) => sha256.convert(utf8.encode(token)).toString();

  /// Cria a sessão e devolve o token puro (só sai na resposta do login).
  Future<({String token, DateTime expiresAt})> create(String userId) async {
    final token = base64Url.encode(List<int>.generate(32, (_) => _random.nextInt(256))).replaceAll('=', '');
    final created = now().toUtc();
    final expiresAt = created.add(ttl);
    await _db.query(
      'INSERT INTO sessions (token_hash, user_id, created_at, expires_at) VALUES (@hash, @user, @created, @expires)',
      {'hash': hashToken(token), 'user': userId, 'created': created, 'expires': expiresAt},
    );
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

  Future<void> revoke(String token) => _db.query(
        'UPDATE sessions SET revoked_at = @now WHERE token_hash = @hash AND revoked_at IS NULL',
        {'hash': hashToken(token), 'now': now().toUtc()},
      );

}
