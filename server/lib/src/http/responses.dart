import 'dart:convert';

import 'package:shelf/shelf.dart';

/// Respostas JSON no formato do contrato 1.0.0 (001).

const _json = {'content-type': 'application/json; charset=utf-8'};

Response jsonOk(Object body, {Map<String, String> headers = const {}}) =>
    Response.ok(jsonEncode(body), headers: {..._json, ...headers});

Response jsonCreated(Object body, {Map<String, String> headers = const {}}) =>
    Response(201, body: jsonEncode(body), headers: {..._json, ...headers});

Response noContent() => Response(204);

/// Envelope de erro: `{ "error": { "code", "message", "details"? } }`.
Response apiError(int status, String code, String message, {Map<String, Object?>? details}) => Response(
      status,
      body: jsonEncode({
        'error': {'code': code, 'message': message, if (details != null) 'details': details},
      }),
      headers: _json,
    );

Response validationError(List<Map<String, String>> fields) =>
    apiError(400, 'validation_error', 'Dados inválidos.', details: {'fields': fields});

Response unauthorized() => apiError(401, 'unauthorized', 'Sessão expirada. Faça login novamente.');

Response demoDisabled() => apiError(403, 'demo_disabled', 'Operação de demonstração indisponível.');

Response serviceUnavailable() =>
    apiError(503, 'service_unavailable', 'Servidor temporariamente indisponível. Tente novamente em instantes.');

/// Dinheiro: centavos → número em reais com 2 casas (ex.: 1490 → 14.9).
num money(int cents) => cents / 100;

/// Data em UTC com `Z`.
String utc(DateTime d) => d.toUtc().toIso8601String();
