import 'package:shelf/shelf.dart';

import 'responses.dart';

/// `POST`/`PUT` com corpo precisam ser `application/json` (`415 unsupported_media_type`).
Middleware jsonOnly() => (inner) => (request) {
      final hasBody = ((request.context['body'] as String?) ?? '').isNotEmpty;
      if (hasBody && (request.method == 'POST' || request.method == 'PUT')) {
        final type = (request.headers['content-type'] ?? '').toLowerCase();
        if (!type.startsWith('application/json')) {
          return apiError(415, 'unsupported_media_type', 'Envie o corpo como application/json.');
        }
      }
      return inner(request);
    };
