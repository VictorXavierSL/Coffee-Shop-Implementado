import 'dart:typed_data';

import 'package:postgres/postgres.dart' show Sql;
import 'package:shelf/shelf.dart';

import '../app_context.dart';
import '../auth/session_service.dart';
import '../auth/users.dart';
import '../http/auth.dart';
import '../http/responses.dart';
import '../validation/validator.dart';

/// Foto de perfil (005 research R5, OWASP File Upload):
/// - `PUT /me/avatar`: corpo binário JPEG ou PNG, conferido pelos **bytes mágicos** (não pelo
///   cabeçalho), até 5 MB. Esta rota fica fora dos filtros globais de 64 KB e de JSON.
/// - `DELETE /me/avatar`: volta às iniciais.
/// - `GET /avatars/{id}`: público (id aleatório), com o tipo certo e `nosniff`.
class AvatarRoutes {
  AvatarRoutes(this.ctx);
  final AppContext ctx;

  static const maxBytes = 5 * 1024 * 1024;

  /// Tipo pelos primeiros bytes: JPEG `FF D8 FF`, PNG `89 50 4E 47 0D 0A 1A 0A`.
  static String? sniff(List<int> b) {
    if (b.length >= 3 && b[0] == 0xFF && b[1] == 0xD8 && b[2] == 0xFF) return 'image/jpeg';
    const png = [0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A];
    if (b.length >= png.length) {
      for (var i = 0; i < png.length; i++) {
        if (b[i] != png[i]) return null;
      }
      return 'image/png';
    }
    return null;
  }

  Future<Response> upload(Request request) async {
    final declared = request.contentLength;
    if (declared != null && declared > maxBytes) return _tooLarge();
    final bytes = BytesBuilder(copy: false);
    await for (final chunk in request.read()) {
      bytes.add(chunk);
      if (bytes.length > maxBytes) return _tooLarge();
    }
    final data = bytes.takeBytes();
    final type = sniff(data);
    if (type == null) {
      return apiError(415, 'unsupported_media_type', 'Envie uma foto JPG ou PNG.');
    }
    final id = SessionService.randomToken(18);
    final now = ctx.now().toUtc();
    await ctx.db.transaction((tx) async {
      await tx.execute(Sql.named('DELETE FROM user_avatars WHERE user_id = @u'), parameters: {'u': request.userId});
      await tx.execute(Sql.named('''
        INSERT INTO user_avatars (id, user_id, content_type, data, created_at)
        VALUES (@id, @u, @type, @data, @now)'''),
          parameters: {'id': id, 'u': request.userId, 'type': type, 'data': data, 'now': now});
      await tx.execute(Sql.named('UPDATE users SET avatar_id = @id WHERE id = @u'),
          parameters: {'id': id, 'u': request.userId});
    });
    return jsonOk(await userJson(ctx, request.userId));
  }

  Future<Response> remove(Request request) async {
    await ctx.db.transaction((tx) async {
      await tx.execute(Sql.named('UPDATE users SET avatar_id = NULL WHERE id = @u'), parameters: {'u': request.userId});
      await tx.execute(Sql.named('DELETE FROM user_avatars WHERE user_id = @u'), parameters: {'u': request.userId});
    });
    return jsonOk(await userJson(ctx, request.userId));
  }

  Future<Response> get(Request request, String id) async {
    if (!Validator.avatarId.hasMatch(id)) return apiError(404, 'not_found', 'Foto não encontrada.');
    final rows = await ctx.db.query('SELECT content_type, data FROM user_avatars WHERE id = @id', {'id': id});
    if (rows.isEmpty) return apiError(404, 'not_found', 'Foto não encontrada.');
    return Response.ok(rows.first[1] as List<int>, headers: {
      'content-type': rows.first[0] as String,
      'x-content-type-options': 'nosniff',
      'cache-control': 'private, max-age=86400',
      'content-security-policy': "default-src 'none'",
    });
  }

  Response _tooLarge() => apiError(413, 'payload_too_large', 'A foto passa de 5 MB. Escolha outra.');
}
