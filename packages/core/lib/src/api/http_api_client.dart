import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;

import '../models/models.dart';
import 'api_client.dart';
import 'browser_client_stub.dart' if (dart.library.js_interop) 'browser_client_web.dart';
import 'network_status.dart';

/// [ApiClient] que fala com o servidor de demonstração por HTTP (spec 002).
///
/// - [baseUrl] já inclui o `/v1` (ex.: `http://localhost:8080/v1`).
/// - Sem internet no aparelho → [ApiException.noInternet]; servidor inalcançável (conexão
///   recusada etc.) → [ApiException.network]; sem resposta em [timeout] → [ApiException.timeout]
///   (os dois últimos são "fora do ar", spec 004 research B3).
///   Uma resposta que chega depois do tempo limite é ignorada.
/// - Respostas de erro voltam como [ApiResponse] (quem chama decide); corpo que não é JSON
///   (ex.: página de erro de um proxy) vira `body == null`.
class HttpApiClient implements ApiClient {
  HttpApiClient(String baseUrl, {http.Client? client, this.timeout = const Duration(seconds: 10)})
      : baseUrl = baseUrl.endsWith('/') ? baseUrl.substring(0, baseUrl.length - 1) : baseUrl,
        _client = client ?? createPlatformClient();

  final String baseUrl;
  final Duration timeout;
  final http.Client _client;

  Uri uriFor(ApiRequest request) {
    final base = Uri.parse('$baseUrl${request.path}');
    return request.query.isEmpty ? base : base.replace(queryParameters: request.query);
  }

  @override
  Future<ApiResponse> send(ApiRequest request) async {
    final message = http.Request(request.method.name.toUpperCase(), uriFor(request))
      ..headers.addAll({'accept': 'application/json', ...request.headers});
    if (request.bytes != null) {
      // Corpo binário (foto de perfil): o Content-Type vem dos cabeçalhos da requisição.
      message.bodyBytes = request.bytes!;
      message.headers['content-type'] = request.headers['Content-Type'] ?? request.headers['content-type'] ?? 'application/octet-stream';
    } else if (request.body != null) {
      message.headers['content-type'] = 'application/json';
      message.body = jsonEncode(request.body);
    }

    final http.Response response;
    try {
      // O tempo limite cobre a conexão, o envio e a leitura do corpo.
      response = await _client.send(message).then(http.Response.fromStream).timeout(request.timeout ?? timeout);
    } on TimeoutException {
      throw ApiException.timeout;
    } on http.ClientException catch (e) {
      throw classifyNetworkFailure('${e.message} $e');
    }

    final isJson = (response.headers['content-type'] ?? 'application/json').contains('json');
    Json? body;
    if (response.bodyBytes.isNotEmpty && isJson) {
      try {
        final decoded = jsonDecode(utf8.decode(response.bodyBytes));
        if (decoded is Map<String, dynamic>) body = decoded;
      } on FormatException {
        body = null;
      }
    }
    return ApiResponse(
      response.statusCode,
      body,
      {for (final e in response.headers.entries) e.key.toLowerCase(): e.value},
      isJson ? null : response.bodyBytes,
    );
  }

  /// Sem internet × fora do ar pelo tipo de falha (research B3), sem pacote: falha de
  /// resolução de nome ou rede inalcançável (errno 7, 101, 11001…) é sem internet; o resto
  /// (conexão recusada, reset) é o servidor que não responde.
  static ApiException classifyNetworkFailure(String message) {
    if (NetworkStatus.isOffline) return ApiException.noInternet;
    final m = message.toLowerCase();
    const offlineHints = [
      'failed host lookup',
      'no address associated',
      'network is unreachable',
      'nodename nor servname',
      'name or service not known',
      'temporary failure in name resolution',
      'errno = 7,',
      'errno = 101',
      'errno = 11001',
      'errno = 51',
    ];
    return offlineHints.any(m.contains) ? ApiException.noInternet : ApiException.network;
  }

  void close() => _client.close();
}
