import 'package:shelf/shelf.dart';

import 'responses.dart';

/// `POST`/`PUT`/`PATCH` com corpo precisam ser `application/json` (`415 unsupported_media_type`).
/// [skip]: rotas que recebem binário (`PUT /me/avatar`).
Middleware jsonOnly({bool Function(Request request)? skip}) => (inner) => (request) {
      if (skip != null && skip(request)) return inner(request);
      final hasBody = ((request.context['body'] as String?) ?? '').isNotEmpty;
      if (hasBody && (request.method == 'POST' || request.method == 'PUT' || request.method == 'PATCH')) {
        final type = (request.headers['content-type'] ?? '').toLowerCase();
        if (!type.startsWith('application/json')) {
          return apiError(415, 'unsupported_media_type', 'Envie o corpo como application/json.');
        }
      }
      return inner(request);
    };
