import 'package:shelf/shelf.dart';

import '../auth/session_service.dart';
import 'request_log.dart';
import 'responses.dart';

/// Exige sessão válida em toda rota conhecida que não é pública (portão de acesso 1.6.0).
/// Rotas desconhecidas passam direto (o roteador responde 404/405).
/// Tentativa negada vai para o log: rota, data/hora e motivo, sem o token.
Middleware requireSession({
  required SessionService sessions,
  required bool Function(Request request) needsSession,
  required void Function(String line) log,
}) =>
    (inner) => (request) async {
          if (!needsSession(request)) return inner(request);
          final header = request.headers['authorization'] ?? '';
          String? reason;
          String? userId;
          String? token;
          if (header.isEmpty) {
            reason = 'sem token';
          } else if (header.length > 200 || !header.startsWith('Bearer ') || header.length <= 7) {
            reason = 'cabeçalho inválido';
          } else {
            token = header.substring(7).trim();
            userId = await sessions.resolve(token);
            if (userId == null) reason = 'token inválido, vencido ou encerrado';
          }
          if (userId == null) {
            log('${DateTime.now().toUtc().toIso8601String()} acesso negado ${request.method} '
                '${safeLogText('/${request.url.path}')}: $reason');
            return unauthorized();
          }
          return inner(request.change(context: {'userId': userId, 'token': token!}));
        };

extension RequestSession on Request {
  String get userId => context['userId']! as String;
  String get token => context['token']! as String;
}
