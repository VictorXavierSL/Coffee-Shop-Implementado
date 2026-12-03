import 'auth/password_hasher.dart';
import 'auth/session_service.dart';
import 'config.dart';
import 'db/database.dart';

/// Dependências compartilhadas pelas rotas do servidor.
class AppContext {
  AppContext({
    required this.config,
    required this.db,
    required this.hasher,
    required this.sessions,
    required this.now,
    required this.log,
  });

  final Config config;
  final Database db;
  final PasswordHasher hasher;
  final SessionService sessions;

  /// Relógio injetável: as regras de tempo (sessão, bloqueio, idempotência) usam este, não o
  /// `now()` do banco, para os testes avançarem o tempo.
  final DateTime Function() now;

  /// Log do servidor (terminal). Nunca recebe senha nem token.
  final void Function(String line) log;
}
