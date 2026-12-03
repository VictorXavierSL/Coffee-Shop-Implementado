import 'dart:convert';

import 'package:shelf/shelf.dart';

import 'responses.dart';

/// Corpo até 64 KB (`413 payload_too_large`). O corpo lido fica em `request.context['body']`.
const maxBodyBytes = 64 * 1024;

/// [skip]: rotas com corpo binário e limite próprio (`PUT /me/avatar`, 5 MB — 005 R5).
Middleware bodyLimit({int limit = maxBodyBytes, bool Function(Request request)? skip}) => (inner) => (request) async {
      if (skip != null && skip(request)) return inner(request);
      final declared = request.contentLength;
      if (declared != null && declared > limit) return _tooLarge();
      final bytes = <int>[];
      await for (final chunk in request.read()) {
        bytes.addAll(chunk);
        if (bytes.length > limit) return _tooLarge();
      }
      final String text;
      try {
        text = utf8.decode(bytes);
      } on FormatException {
        return validationError([
          {'field': 'body', 'rule': 'encoding'},
        ]);
      }
      return inner(request.change(context: {'body': text}));
    };

Response _tooLarge() => apiError(413, 'payload_too_large', 'Corpo da requisição acima de 64 KB.');

/// Lê o corpo JSON (objeto). Corpo vazio → `{}` quando [allowEmpty]; senão `400 validation_error`.
({Map<String, dynamic>? json, Response? error}) jsonBody(Request request, {bool allowEmpty = false}) {
  final text = (request.context['body'] as String?) ?? '';
  if (text.trim().isEmpty) {
    return allowEmpty
        ? (json: <String, dynamic>{}, error: null)
        : (json: null, error: validationError([
            {'field': 'body', 'rule': 'required'},
          ]));
  }
  try {
    final decoded = jsonDecode(text);
    if (decoded is Map<String, dynamic>) return (json: decoded, error: null);
  } on FormatException {
    // cai no erro abaixo
  }
  return (json: null, error: validationError([
    {'field': 'body', 'rule': 'json'},
  ]));
}
