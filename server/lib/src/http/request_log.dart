import 'package:shelf/shelf.dart';

/// Log seguro (002 research S2): método, rota sem query, status e tempo.
/// Nunca registra corpo, senha nem token; quebras de linha são neutralizadas.
Middleware requestLog({void Function(String line)? out}) {
  final write = out ?? print;
  return (inner) => (request) async {
        final watch = Stopwatch()..start();
        final response = await inner(request);
        write('${DateTime.now().toUtc().toIso8601String()} ${request.method} '
            '${safeLogText('/${request.url.path}')} ${response.statusCode} ${watch.elapsedMilliseconds}ms');
        return response;
      };
}

/// Neutraliza quebras de linha e caracteres de controle e corta textos longos (log injection).
String safeLogText(String value, {int max = 200}) {
  final clean = value.replaceAll(RegExp(r'[\x00-\x1F\x7F]'), '?');
  return clean.length > max ? '${clean.substring(0, max)}…' : clean;
}
