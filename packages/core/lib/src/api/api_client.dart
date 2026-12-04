import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

import '../models/models.dart';

enum HttpMethod { get, post, put, patch, delete }

/// Requisição no formato HTTP — o mesmo descrito no contrato
/// (`packages/api_contract/openapi.yaml`, resumo em `docs/API.md`).
@immutable
class ApiRequest {
  const ApiRequest({
    required this.method,
    required this.path,
    this.query = const {},
    this.headers = const {},
    this.body,
    this.bytes,
    this.timeout,
  });

  final HttpMethod method;

  /// Tempo limite só desta requisição; `null` = o padrão do cliente (10 s). O envio do pedido
  /// com cartão usa 20 s (007 research R12: o banco tem até 15 s).
  final Duration? timeout;

  /// Caminho sem o prefixo `/v1` (ex.: `/orders/quote`); quem envia acrescenta o endereço base.
  final String path;
  final Map<String, String> query;
  final Map<String, String> headers;
  final Json? body;

  /// Corpo binário (foto de perfil, 005). Com ele, [body] é ignorado; o `Content-Type` vai em
  /// [headers].
  final List<int>? bytes;

  ApiRequest withHeader(String name, String value) => ApiRequest(
        method: method,
        path: path,
        query: query,
        headers: {...headers, name: value},
        body: body,
        bytes: bytes,
        timeout: timeout,
      );

  @override
  String toString() => '${method.name.toUpperCase()} $path';
}

@immutable
class ApiResponse {
  const ApiResponse(this.statusCode, [this.body, this.headers = const {}, this.bytes]);

  final int statusCode;
  final Json? body;

  /// Cabeçalhos da resposta, com o nome em minúsculas (ex.: `idempotent-replayed`).
  final Map<String, String> headers;

  /// Corpo bruto quando não é JSON (ex.: `GET /avatars/{id}`).
  final List<int>? bytes;

  bool get isSuccess => statusCode >= 200 && statusCode < 300;
}

/// Erro de API padronizado: `{ "error": { "code", "message", "details"? } }`.
class ApiException implements Exception {
  const ApiException({
    required this.statusCode,
    required this.code,
    required this.message,
    this.details,
  });

  factory ApiException.fromResponse(ApiResponse response) {
    final error = response.body?['error'];
    final map = error is Map ? error.cast<String, dynamic>() : null;
    final code = map?['code'];
    final message = map?['message'];
    final details = map?['details'];
    return ApiException(
      statusCode: response.statusCode,
      code: code is String ? code : 'unknown_error',
      message: message is String ? message : 'Erro inesperado (${response.statusCode}).',
      details: details is Map ? details.cast<String, dynamic>() : null,
    );
  }

  /// Sem conexão (o aparelho não alcançou o servidor).
  static const network = ApiException(
    statusCode: 0,
    code: 'network_error',
    message: 'Sem conexão. Verifique sua internet.',
  );

  /// O aparelho está sem internet (spec 004, research B3): falha de resolução de nome, rede
  /// inalcançável ou, na web, `navigator.onLine == false`. Não é "fora do ar".
  static const noInternet = ApiException(
    statusCode: 0,
    code: 'no_internet',
    message: 'Sem conexão com a internet.',
  );

  /// O servidor não respondeu dentro do tempo limite (10 s, spec 004).
  static const timeout = ApiException(
    statusCode: 0,
    code: 'timeout',
    message: 'O servidor não respondeu a tempo.',
  );

  final int statusCode;
  final String code;
  final String message;

  /// Informações extras do erro (ex.: `fields`, `retryAfterSeconds`).
  final Json? details;

  bool get isUnauthorized => statusCode == 401;

  /// Sem internet no aparelho (spec 004): tela própria, separada do fora do ar.
  bool get isNoInternet => code == 'no_internet';

  /// O servidor está fora do ar ou não respondeu (002 US3): sem rede, tempo esgotado ou 5xx.
  /// Leituras podem ser repetidas sozinhas; o envio do pedido só por toque.
  bool get isServerDown =>
      code == 'network_error' || code == 'timeout' || const {500, 502, 503, 504}.contains(statusCode);

  /// Erro de regra de negócio (4xx com código do contrato): mostra a mensagem, não repete.
  bool get isBusiness => statusCode >= 400 && statusCode < 500;

  /// Segundos até poder tentar de novo (`429 account_locked`).
  int? get retryAfterSeconds {
    final v = details?['retryAfterSeconds'];
    return v is int ? v : null;
  }

  @override
  String toString() => 'ApiException($statusCode, $code): $message';
}

/// PROTOCOLO do servidor (Strategy).
///
/// O app inteiro depende só deste contrato. O app usa o `HttpApiClient` (servidor
/// separado, spec 002); o [MockApiClient] em memória fica para os testes.
abstract interface class ApiClient {
  Future<ApiResponse> send(ApiRequest request);
}

/// Atalhos de uso: `client.get('/products')`, `client.post('/auth/login', body)`.
extension ApiClientX on ApiClient {
  Future<Json?> get(String path, {Map<String, String> query = const {}}) =>
      _expect(ApiRequest(method: HttpMethod.get, path: path, query: query));

  Future<Json?> post(String path, [Json? body, Map<String, String> headers = const {}, Duration? timeout]) =>
      _expect(ApiRequest(method: HttpMethod.post, path: path, body: body, headers: headers, timeout: timeout));

  Future<Json?> put(String path,
          [Json? body, Map<String, String> query = const {}, Map<String, String> headers = const {}]) =>
      _expect(ApiRequest(method: HttpMethod.put, path: path, body: body, query: query, headers: headers));

  Future<Json?> patch(String path, [Json? body]) =>
      _expect(ApiRequest(method: HttpMethod.patch, path: path, body: body));

  Future<Json?> delete(String path, {Map<String, String> query = const {}}) =>
      _expect(ApiRequest(method: HttpMethod.delete, path: path, query: query));

  Future<Json?> _expect(ApiRequest request) async {
    final ApiResponse response;
    try {
      response = await send(request);
    } on ApiException {
      rethrow;
    } on TimeoutException {
      throw ApiException.timeout;
    } on http.ClientException {
      // Falha de rede (inclui SocketException no Android/iOS e erro de XHR na web).
      throw ApiException.network;
    }
    // Qualquer outro erro é bug e sobe como está (não vira "sem conexão").
    if (!response.isSuccess) throw ApiException.fromResponse(response);
    return response.body;
  }
}
