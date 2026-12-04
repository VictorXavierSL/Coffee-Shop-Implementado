import 'dart:convert';

import 'package:shelf/shelf.dart';

import '../db/database.dart';

/// Números do status do servidor (027 R5 e R6), guardados em memória numa janela de 5 minutos:
/// tempo de resposta médio e pedidos criados por minuto. Também guarda o último resultado dos
/// serviços externos (mapa e CEP), que as próprias rotas informam, para o status não chamar os
/// serviços públicos a cada 30 s.
class Metrics {
  Metrics({DateTime Function()? now})
      : _now = now ?? DateTime.now,
        upSince = (now ?? DateTime.now)().toUtc();

  final DateTime Function() _now;

  /// Quando o servidor subiu.
  final DateTime upSince;

  static const window = Duration(minutes: 5);

  final _responses = <({DateTime at, int ms})>[];
  final _orders = <DateTime>[];

  /// Último resultado de cada serviço externo: `ok`, `slow`, `fallback` ou `down`.
  final _external = <String, ({String state, int? latencyMs, DateTime at})>{};

  void _trim(DateTime now) {
    final limit = now.subtract(window);
    _responses.removeWhere((r) => r.at.isBefore(limit));
    _orders.removeWhere((at) => at.isBefore(limit));
  }

  void recordResponse(Duration elapsed) {
    final now = _now().toUtc();
    _responses.add((at: now, ms: elapsed.inMilliseconds));
    _trim(now);
  }

  void recordOrder() {
    final now = _now().toUtc();
    _orders.add(now);
    _trim(now);
  }

  /// Tempo de resposta médio da janela, em ms (0 sem chamadas).
  int get averageResponseMs {
    _trim(_now().toUtc());
    if (_responses.isEmpty) return 0;
    return (_responses.fold<int>(0, (a, r) => a + r.ms) / _responses.length).round();
  }

  /// Pedidos criados por minuto na janela, com uma casa.
  double get ordersPerMinute {
    _trim(_now().toUtc());
    return (_orders.length / window.inMinutes * 10).round() / 10;
  }

  /// O serviço externo [service] (`map` ou `cep`) respondeu agora.
  void reportExternal(String service, String state, {int? latencyMs}) =>
      _external[service] = (state: state, latencyMs: latencyMs, at: _now().toUtc());

  ({String state, int? latencyMs, DateTime at})? lastExternal(String service) => _external[service];
}

/// Middleware do status (027): mede o tempo de resposta, conta os pedidos criados e grava cada
/// erro do contrato em `error_events` só com o código e o status (sem conta, rota nem corpo).
/// Uma falha ao gravar nunca muda a resposta.
Middleware metricsMiddleware(Metrics metrics, Database db, DateTime Function() now) => (inner) => (request) async {
      final watch = Stopwatch()..start();
      final response = await inner(request);
      metrics.recordResponse(watch.elapsed);
      if (request.method == 'POST' && request.url.path == 'v1/orders' && response.statusCode == 201) {
        metrics.recordOrder();
      }
      if (response.statusCode < 400) return response;
      final text = await response.readAsString();
      final code = envelopeErrorCode(text);
      if (code != null) {
        try {
          await db.query('INSERT INTO error_events (code, status, created_at) VALUES (@code, @status, @at)',
              {'code': code, 'status': response.statusCode, 'at': now().toUtc()});
        } catch (_) {
          // Banco fora: o erro não é contado; a resposta segue igual.
        }
      }
      return response.change(body: text);
    };

/// Código do envelope de erro (`{ "error": { "code" } }`), ou `null`. Só códigos do contrato
/// (letras minúsculas e `_`), nunca texto vindo de fora.
String? envelopeErrorCode(String body) {
  try {
    final json = jsonDecode(body);
    final code = json is Map && json['error'] is Map ? (json['error'] as Map)['code'] : null;
    return code is String && RegExp(r'^[a-z_]{1,60}$').hasMatch(code) ? code : null;
  } on FormatException {
    return null;
  }
}
