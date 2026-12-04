import 'dart:async';

import 'package:shelf/shelf.dart';

import '../app_context.dart';
import '../config.dart';
import '../db/database.dart';
import '../http/responses.dart';

/// Status do servidor (027 US3, R4–R6): a cor de cada serviço, os números do servidor e os erros
/// das últimas 24 horas por código. As amostras ficam em `health_samples` por 24 h.
class StatusRoutes {
  StatusRoutes(this.ctx);

  final AppContext ctx;

  /// Intervalo entre as verificações (FR-005).
  static const interval = Duration(seconds: 30);

  /// Acima disso o serviço fica amarelo (lento).
  static const slowMs = 1000;

  static const _labels = {
    'server': 'Servidor',
    'database': 'Banco de dados',
    'map': 'Serviço de mapa',
    'cep': 'Serviço de CEP',
    'payment': 'Banco de pagamento',
    'pix': 'Pix',
    'nfce': 'Emissor da NFC-e',
    'email': 'Envio de e-mail',
  };

  List<Map<String, Object?>>? _last;
  DateTime? _lastAt;
  Timer? _timer;

  /// Verifica a cada 30 s (o `bin/server.dart` liga; os testes chamam [sample]).
  void start() {
    _timer ??= Timer.periodic(interval, (_) async {
      try {
        await sample();
      } catch (e) {
        ctx.log('Status: verificação falhou ($e)');
      }
    });
  }

  void stop() {
    _timer?.cancel();
    _timer = null;
  }

  /// Uma verificação: testa o banco, lê o último resultado do mapa e do CEP, grava as amostras e
  /// apaga as de mais de 24 h.
  Future<List<Map<String, Object?>>> sample() async {
    final now = ctx.now().toUtc();
    final services = <Map<String, Object?>>[];
    void add(String id, String state, int? ms, {bool simulated = false}) => services.add({
          'id': id,
          'label': _labels[id],
          'state': state,
          'latencyMs': ms,
          'simulated': simulated,
          'checkedAt': utc(now),
        });

    final average = ctx.metrics.averageResponseMs;
    add('server', average > slowMs ? 'slow' : 'ok', average);

    final watch = Stopwatch()..start();
    var dbUp = true;
    try {
      await ctx.db.query('SELECT 1');
    } on DatabaseUnavailable {
      dbUp = false;
    }
    final dbMs = watch.elapsedMilliseconds;
    add('database', !dbUp ? 'down' : (dbMs > slowMs ? 'slow' : 'ok'), dbMs);

    for (final (id, simulatedConfig) in [
      ('map', ctx.config.mapProvider == 'simulated'),
      ('cep', ctx.config.cepProvider == 'simulated'),
    ]) {
      if (simulatedConfig) {
        add(id, 'fallback', null, simulated: true); // plano B sempre: amarelo
        continue;
      }
      final last = ctx.metrics.lastExternal(id);
      final fresh = last != null && now.difference(last.at) < const Duration(hours: 24);
      add(id, fresh ? last.state : 'ok', fresh ? last.latencyMs : null);
    }
    add('payment', 'ok', null, simulated: true);
    add('pix', 'ok', null, simulated: true);
    add('nfce', 'ok', null, simulated: ctx.config.fiscalIssuer == 'simulated');
    add('email', 'ok', null, simulated: ctx.config.mailer == 'demo');

    if (dbUp) {
      try {
        for (final s in services) {
          await ctx.db.query('''
            INSERT INTO health_samples (service, state, latency_ms, created_at)
            VALUES (@service, @state, @ms, @at)''', {'service': s['id'], 'state': s['state'], 'ms': s['latencyMs'], 'at': now});
        }
        final limit = now.subtract(const Duration(hours: 24));
        await ctx.db.query('DELETE FROM health_samples WHERE created_at < @limit', {'limit': limit});
        await ctx.db.query('DELETE FROM error_events WHERE created_at < @limit', {'limit': limit});
      } on DatabaseUnavailable {
        // O banco caiu entre a verificação e a gravação: a próxima verificação mostra.
      }
    }
    _last = services;
    _lastAt = now;
    return services;
  }

  /// `GET /admin/status`. Verifica na hora se a última verificação tem mais de 30 s.
  Future<Response> status(Request request) async {
    if (request.url.queryParameters.isNotEmpty) {
      return validationError([
        for (final k in request.url.queryParameters.keys) {'field': k, 'rule': 'unknown'},
      ]);
    }
    final now = ctx.now().toUtc();
    final services = (_last == null || _lastAt == null || now.difference(_lastAt!) >= interval) ? await sample() : _last!;
    final since = now.subtract(const Duration(hours: 24));
    final errors = await ctx.db.query('''
      SELECT code, count(*)::int FROM error_events WHERE created_at >= @since
       GROUP BY code ORDER BY count(*) DESC, code''', {'since': since});
    final history = await ctx.db.query('''
      SELECT service, state, count(*)::int FROM health_samples WHERE created_at >= @since
       GROUP BY service, state''', {'since': since});
    final counts = <String, Map<String, int>>{};
    for (final r in history) {
      (counts[r[0] as String] ??= {'ok': 0, 'slow': 0, 'fallback': 0, 'down': 0})[r[1] as String] = r[2] as int;
    }
    final queue = await ctx.db.query('SELECT count(*)::int FROM delivery_reviews WHERE decided_at IS NULL');
    return jsonOk({
      'services': [
        for (final s in services)
          {...s, 'history24h': counts[s['id']] ?? const {'ok': 0, 'slow': 0, 'fallback': 0, 'down': 0}},
      ],
      'averageResponseMs': ctx.metrics.averageResponseMs,
      'ordersPerMinute': ctx.metrics.ordersPerMinute,
      'upSince': utc(ctx.metrics.upSince),
      'serverVersion': Config.serverVersion,
      'contractVersion': Config.contractVersion,
      'reviewQueue': queue.first[0],
      'errors24h': [
        for (final r in errors) {'code': r[0], 'count': r[1]},
      ],
      'computedAt': utc(now),
    });
  }
}
