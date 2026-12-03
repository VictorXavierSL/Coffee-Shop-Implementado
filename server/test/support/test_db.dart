import 'dart:convert';

import 'package:api_contract/api_contract.dart';
import 'package:coffee_server/server.dart';
import 'package:shelf/shelf.dart';

/// Banco de teste (`coffee_test`), com a senha de `server/.env`. Sem Postgres, os testes que
/// pedem banco são pulados com "Postgres não disponível".
class TestServer {
  TestServer._(this.ctx, this.clock, this.logLines);

  final AppContext ctx;
  final TestClock clock;
  final List<String> logLines;

  static const demoKey = 'chave-de-teste-do-servidor';
  static const skipReason = 'Postgres não disponível';

  /// Conecta, migra e restaura o seed. Devolve `null` sem Postgres.
  static Future<TestServer?> open({bool demoMode = true}) async {
    final Config base;
    try {
      base = Config.fromEnvironment();
    } on ConfigException {
      return null;
    }
    final config = base.copyWith(databaseName: 'coffee_test', demoMode: demoMode, demoResetKey: demoKey, bcryptCost: 4);
    final clock = TestClock();
    final lines = <String>[];
    final db = Database(config);
    try {
      await db.connect(attempts: 1);
    } on DatabaseUnavailable {
      await db.close();
      return null;
    }
    final ctx = AppContext(
      config: config,
      db: db,
      hasher: PasswordHasher(cost: config.bcryptCost),
      sessions: SessionService(db, ttl: config.sessionTtl, now: clock.call),
      now: clock.call,
      log: lines.add,
    );
    await db.migrate();
    final server = TestServer._(ctx, clock, lines);
    await server.reset();
    return server;
  }

  /// Mesmo banco e relógio, outra configuração (ex.: `DEMO_MODE=false`).
  AppContext variant({bool? demoMode}) => AppContext(
        config: ctx.config.copyWith(demoMode: demoMode),
        db: ctx.db,
        hasher: ctx.hasher,
        sessions: ctx.sessions,
        now: ctx.now,
        log: logLines.add,
      );

  Future<void> reset() async {
    clock.reset();
    await SeedBase(ctx.db, ctx.hasher).reset();
  }

  Future<void> close() => ctx.db.close();
}

/// Relógio que os testes avançam sem esperar.
class TestClock {
  Duration _offset = Duration.zero;
  DateTime call() => DateTime.now().toUtc().add(_offset);
  void advance(Duration d) => _offset += d;
  void reset() => _offset = Duration.zero;
}

/// Adaptador: a bateria chamando o handler do servidor direto (sem rede).
ContractCaller handlerCaller(Handler handler) => (request) async {
      final uri = Uri(
        scheme: 'http',
        host: 'localhost',
        path: '/v1${request.path}',
        queryParameters: request.query.isEmpty ? null : request.query,
      );
      final response = await handler(Request(
        request.method,
        uri,
        headers: {
          ...request.headers,
          if (request.body != null) 'content-type': 'application/json',
        },
        body: request.body == null ? null : jsonEncode(request.body),
      ));
      final text = await response.readAsString();
      final headers = {for (final e in response.headers.entries) e.key.toLowerCase(): e.value};
      return ContractResponse(
        response.statusCode,
        text.isEmpty ? null : jsonDecode(text) as Map<String, dynamic>,
        headers,
      );
    };
