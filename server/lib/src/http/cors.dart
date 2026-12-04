import 'package:shelf/shelf.dart';

/// CORS para o app web (qualquer porta) aberto em `localhost`/`127.0.0.1` ou num endereço da
/// **rede local** (10.x.x.x, 172.16–31.x.x, 192.168.x.x), para o acesso pelo celular via link
/// (decisão do dono, 2026-12-02). Páginas de endereços da internet continuam recusadas.
/// Onda 2 (005 R1): `Access-Control-Allow-Credentials: true` só para essas origens, para o cookie
/// `cs_remember` da conta lembrada; origem de fora não recebe cabeçalho nenhum.
final _allowed = RegExp(
  r'^https?://('
  r'localhost'
  r'|127\.0\.0\.1'
  r'|10\.\d{1,3}\.\d{1,3}\.\d{1,3}'
  r'|192\.168\.\d{1,3}\.\d{1,3}'
  r'|172\.(1[6-9]|2\d|3[01])\.\d{1,3}\.\d{1,3}'
  r')(:\d{1,5})?$',
);

const _allowHeaders = 'Authorization, Content-Type, Idempotency-Key, X-Demo-Key';
const _exposeHeaders = 'X-Contract-Version, Idempotent-Replayed';

Middleware cors() => (inner) => (request) async {
      final origin = request.headers['origin'];
      final allowed = origin != null && _allowed.hasMatch(origin);
      final headers = allowed
          ? {
              'access-control-allow-origin': origin,
              'access-control-allow-methods': 'GET, POST, PUT, PATCH, DELETE, OPTIONS',
              'access-control-allow-headers': _allowHeaders,
              'access-control-expose-headers': _exposeHeaders,
              'access-control-max-age': '600',
              'access-control-allow-credentials': 'true',
              'vary': 'Origin',
            }
          : const <String, String>{};
      if (request.method == 'OPTIONS') return Response(204, headers: headers);
      final response = await inner(request);
      return response.change(headers: headers);
    };
