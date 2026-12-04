import 'package:api_contract/api_contract.dart';
import 'package:core/core.dart';

/// Adaptador: a bateria única de `packages/api_contract` chamando um [ApiClient] do app
/// (o simulador em memória ou o `HttpApiClient`).
ContractCaller callerFor(ApiClient client) => (request) async {
      final response = await client.send(ApiRequest(
        method: switch (request.method) {
          'GET' => HttpMethod.get,
          'POST' => HttpMethod.post,
          'PUT' => HttpMethod.put,
          'PATCH' => HttpMethod.patch,
          'DELETE' => HttpMethod.delete,
          final m => throw ArgumentError('método sem suporte: $m'),
        },
        path: request.path,
        query: request.query,
        headers: request.headers,
        body: request.body,
        bytes: request.rawBody,
      ));
      return ContractResponse(response.statusCode, response.body, response.headers, response.bytes);
    };
