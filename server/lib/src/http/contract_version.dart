import 'package:shelf/shelf.dart';

import '../config.dart';

/// `X-Contract-Version` em toda resposta (001 research R3).
Middleware contractVersion() => (inner) => (request) async {
      final response = await inner(request);
      return response.change(headers: {'x-contract-version': Config.contractVersion});
    };
