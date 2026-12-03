import 'dart:io';

import 'package:shelf/shelf.dart';

import '../db/database.dart';
import 'responses.dart';

/// Qualquer exceção vira `500 internal_error` sem detalhes; o detalhe vai só para o log.
/// Banco fora ou lento → `503 service_unavailable`.
Middleware errorBoundary({void Function(String line)? out}) {
  final write = out ?? (String l) => stderr.writeln(l);
  return (inner) => (request) async {
        try {
          return await inner(request);
        } on DatabaseUnavailable catch (e) {
          write('Banco indisponível em ${request.method} /${request.url.path}: $e');
          return serviceUnavailable();
        } on HijackException {
          rethrow;
        } catch (e, stack) {
          write('Erro interno em ${request.method} /${request.url.path}: $e\n$stack');
          return apiError(500, 'internal_error', 'Erro inesperado. Tente novamente.');
        }
      };
}
