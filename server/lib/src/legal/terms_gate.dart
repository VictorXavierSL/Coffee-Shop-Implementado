import 'package:shelf/shelf.dart';

import '../app_context.dart';
import '../http/responses.dart';
import 'legal_service.dart';

/// Barreira do aceite (021-A research R2): com a sessão aberta e o aceite das versões vigentes em
/// falta, as rotas autenticadas respondem `403 terms_acceptance_required`. Ficam livres
/// `GET /me`, `POST /me/legal-acceptance` e `POST /auth/logout` (e as rotas públicas, que nem
/// chegam aqui com sessão). Assim o aceite não pode ser pulado por chamada direta.
Middleware termsGate(AppContext ctx) {
  final legal = LegalService(ctx);
  const free = {'GET v1/me', 'POST v1/me/legal-acceptance', 'POST v1/auth/logout'};
  return (inner) => (request) async {
        final userId = request.context['userId'] as String?;
        if (userId == null || free.contains('${request.method} ${request.url.path}')) return inner(request);
        if (await legal.hasAccepted(userId)) return inner(request);
        return apiError(
          403,
          'terms_acceptance_required',
          'Atualizamos nossos termos. Aceite para continuar.',
          details: await legal.currentDetails(),
        );
      };
}
