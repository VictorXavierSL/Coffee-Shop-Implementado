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
    // Banco do pagamento sem espera nos testes (PAYMENT_DELAY_MS=0, 007 plan).
    final config = base.copyWith(
        databaseName: 'coffee_test',
        demoMode: demoMode,
        demoResetKey: demoKey,
        bcryptCost: 4,
        paymentDelayMin: Duration.zero,
        paymentDelayMax: Duration.zero,
        // 015: o banco do Pix só responde pelo atalho (o prazo de 10 min vence antes).
        pixSettleMin: const Duration(hours: 1),
        pixSettleMax: const Duration(hours: 1),
        // 008: os testes nunca chamam o serviço de mapa (plano B determinístico).
        mapProvider: 'simulated');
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
      cepProvider: SimulatedCepProvider(),
    );
    await db.migrate();
    final server = TestServer._(ctx, clock, lines);
    await server.reset();
    return server;
  }

  /// Mesmo banco e relógio, outra configuração (ex.: `DEMO_MODE=false`, `MAILER=smtp`).
  AppContext variant({bool? demoMode, String? mailer, MapProvider? mapProvider}) => AppContext(
        config: ctx.config.copyWith(demoMode: demoMode, mailer: mailer),
        db: ctx.db,
        hasher: ctx.hasher,
        sessions: ctx.sessions,
        now: ctx.now,
        log: logLines.add,
        cepProvider: ctx.cepProvider,
        externalProvider: ctx.externalProvider,
        mapProvider: mapProvider,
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
///
/// [ip] simula o IP da conexão (limites por IP da 005 R3).
ContractCaller handlerCaller(Handler handler, {String ip = '127.0.0.1'}) => (request) async {
      final uri = Uri(
        scheme: 'http',
        host: 'localhost',
        path: '/v1${request.path}',
        queryParameters: request.query.isEmpty ? null : request.query,
      );
      final Object? body = request.rawBody ?? (request.body == null ? null : jsonEncode(request.body));
      final response = await handler(Request(
        request.method,
        uri,
        headers: {
          if (request.body != null && request.rawBody == null) 'content-type': 'application/json',
          ...request.headers,
        },
        body: body,
        context: {'test.ip': ip},
      ));
      final bytes = await response.read().fold<List<int>>(<int>[], (a, b) => a..addAll(b));
      final headers = {for (final e in response.headers.entries) e.key.toLowerCase(): e.value};
      final isJson = (headers['content-type'] ?? '').contains('json');
      return ContractResponse(
        response.statusCode,
        bytes.isEmpty || !isJson ? null : jsonDecode(utf8.decode(bytes)) as Map<String, dynamic>,
        headers,
        isJson ? null : bytes,
      );
    };
