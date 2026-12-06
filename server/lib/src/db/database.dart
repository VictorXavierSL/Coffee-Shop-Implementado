import 'dart:async';
import 'dart:io';

import 'package:postgres/postgres.dart';

import '../config.dart';

/// O banco caiu ou não respondeu a tempo → a rota responde `503 service_unavailable`.
class DatabaseUnavailable implements Exception {
  DatabaseUnavailable([this.cause]);
  final Object? cause;

  @override
  String toString() => 'DatabaseUnavailable($cause)';
}

/// Acesso ao Postgres: pool, migrações e transações.
///
/// Regras (002 research S3/S11): só `Sql.named` com parâmetros (nunca texto concatenado),
/// `statement_timeout` de 5 s, conexão perdida → [DatabaseUnavailable] e uma conexão nova na
/// próxima requisição.
class Database {
  Database(this.config)
      : _pool = Pool.withEndpoints(
          [
            Endpoint(
              host: config.databaseHost,
              port: config.databasePort,
              database: config.databaseName,
              username: config.databaseUser,
              password: config.databasePassword,
            ),
          ],
          settings: PoolSettings(
            maxConnectionCount: 10,
            sslMode: SslMode.disable,
            connectTimeout: const Duration(seconds: 3),
            queryTimeout: const Duration(seconds: 6),
            idleCheckAfter: const Duration(seconds: 20),
            onOpen: (c) async {
              await c.execute("SET statement_timeout = '5s'");
              await c.execute("SET TIME ZONE 'UTC'");
            },
          ),
        );

  final Config config;
  final Pool<Object?> _pool;

  /// Mensagem de banco fora, sem segredos (FR-009 da 002).
  String get unavailableMessage =>
      'Banco de dados indisponível em ${config.databaseHost}:${config.databasePort}. '
      'Veja o README, seção Servidor de demonstração.';

  /// Confere a conexão com até [attempts] tentativas e espera crescente.
  Future<void> connect({int attempts = 5, Duration firstWait = const Duration(milliseconds: 300)}) async {
    var wait = firstWait;
    for (var i = 1; ; i++) {
      try {
        await query('SELECT 1');
        return;
      } on DatabaseUnavailable {
        if (i >= attempts) rethrow;
        await Future<void>.delayed(wait);
        wait *= 2;
      }
    }
  }

  /// `true` se o banco responde agora (usado pelo `GET /health`).
  Future<bool> isUp() async {
    try {
      await query('SELECT 1');
      return true;
    } on DatabaseUnavailable {
      return false;
    }
  }

  /// Consulta parametrizada fora de transação.
  Future<Result> query(String sql, [Map<String, Object?> params = const {}]) =>
      guard(() => _pool.execute(Sql.named(sql), parameters: params));

  /// Transação curta (sem chamada externa dentro — 002 research S11).
  Future<R> transaction<R>(Future<R> Function(TxSession tx) fn) => guard(() => _pool.runTx(fn));

  /// Traduz falha de conexão/tempo em [DatabaseUnavailable].
  static Future<R> guard<R>(Future<R> Function() fn) async {
    try {
      return await fn();
    } on ServerException catch (e) {
      final code = e.code ?? '';
      // 08 = conexão, 57 = cancelada/desligando (inclui statement_timeout 57014), 53 = recursos.
      if (code.startsWith('08') || code.startsWith('57') || code.startsWith('53')) {
        throw DatabaseUnavailable(code);
      }
      rethrow;
    } on PgException catch (e) {
      throw DatabaseUnavailable(e.runtimeType);
    } on SocketException catch (e) {
      throw DatabaseUnavailable(e.runtimeType);
    } on TimeoutException catch (e) {
      throw DatabaseUnavailable(e.runtimeType);
    }
  }

  /// Aplica `migrations/*.sql` em ordem e registra em `schema_migrations`.
  /// Devolve as versões aplicadas agora.
  Future<List<String>> migrate({String directory = 'migrations'}) async {
    await query('''
      CREATE TABLE IF NOT EXISTS schema_migrations (
        version TEXT PRIMARY KEY,
        applied_at TIMESTAMPTZ NOT NULL DEFAULT now()
      )''');
    final done = (await query('SELECT version FROM schema_migrations'))
        .map((r) => r[0] as String)
        .toSet();
    final dir = Directory(directory);
    if (!dir.existsSync()) throw StateError('Pasta de migrações não encontrada: $directory');
    final files = dir.listSync().whereType<File>().where((f) => f.path.endsWith('.sql')).toList()
      ..sort((a, b) => a.path.compareTo(b.path));
    final applied = <String>[];
    for (final file in files) {
      final version = file.uri.pathSegments.last.replaceAll('.sql', '');
      if (done.contains(version)) continue;
      final sql = file.readAsStringSync();
      await transaction((tx) async {
        // Arquivo inteiro como script (só DDL do próprio repositório, sem parâmetros).
        await tx.execute(sql, queryMode: QueryMode.simple);
        await tx.execute(Sql.named('INSERT INTO schema_migrations (version) VALUES (@v)'),
            parameters: {'v': version});
      });
      applied.add(version);
    }
    return applied;
  }

  /// Limpeza feita na subida e no reset (002 research S11): tentativas sem bloqueio e sem uso
  /// há 24 h, chaves de idempotência com mais de 24 h e sessões vencidas.
  Future<void> cleanup(DateTime now) async {
    final params = {'now': now.toUtc()};
    await query('''
      DELETE FROM login_attempts
       WHERE (locked_until IS NULL OR locked_until < @now)
         AND updated_at < CAST(@now AS TIMESTAMPTZ) - INTERVAL '24 hours' ''', params);
    await query("DELETE FROM idempotency_keys WHERE created_at < CAST(@now AS TIMESTAMPTZ) - INTERVAL '24 hours'", params);
    await query('DELETE FROM sessions WHERE expires_at < @now OR revoked_at IS NOT NULL', params);
    // Onda 2 (005, 014-A): lembretes vencidos ou esquecidos, contadores por IP parados, códigos de
    // recuperação vencidos, caixa de demonstração com mais de 24 h e consultas de CEP vencidas.
    await query('DELETE FROM remembered_devices WHERE expires_at < @now OR revoked_at IS NOT NULL', params);
    await query('''
      DELETE FROM ip_attempts
       WHERE (locked_until IS NULL OR locked_until < @now)
         AND window_start < CAST(@now AS TIMESTAMPTZ) - INTERVAL '24 hours' ''', params);
    await query("DELETE FROM password_resets WHERE expires_at < CAST(@now AS TIMESTAMPTZ) - INTERVAL '24 hours'", params);
    await query("DELETE FROM demo_inbox WHERE created_at < CAST(@now AS TIMESTAMPTZ) - INTERVAL '24 hours'", params);
    await query('DELETE FROM cep_lookups WHERE expires_at < @now', params);
  }

  Future<void> close() => _pool.close();

  /// Cria o banco de [config] se ele não existir (009 T002: o `coffee_esteira` da esteira).
  /// Conecta no banco `postgres` com as mesmas credenciais. Devolve `true` se criou agora.
  ///
  /// O nome não pode ir como parâmetro no `CREATE DATABASE`, então só nomes simples passam
  /// (letras minúsculas, números e `_`), conferidos antes (princípio VIII).
  static Future<bool> ensureExists(Config config) async {
    final name = config.databaseName;
    if (!RegExp(r'^[a-z][a-z0-9_]{0,62}$').hasMatch(name)) {
      throw ArgumentError('Nome de banco inválido para criar: use letras minúsculas, números e _.');
    }
    final Connection conn;
    try {
      conn = await Connection.open(
        Endpoint(
          host: config.databaseHost,
          port: config.databasePort,
          database: 'postgres',
          username: config.databaseUser,
          password: config.databasePassword,
        ),
        settings: const ConnectionSettings(sslMode: SslMode.disable, connectTimeout: Duration(seconds: 3)),
      );
    } on Object catch (e) {
      throw DatabaseUnavailable(e.runtimeType);
    }
    try {
      final found = await conn.execute(Sql.named('SELECT 1 FROM pg_database WHERE datname = @n'), parameters: {'n': name});
      if (found.isNotEmpty) return false;
      await conn.execute("CREATE DATABASE $name ENCODING 'UTF8' TEMPLATE template0");
      return true;
    } finally {
      await conn.close();
    }
  }
}
