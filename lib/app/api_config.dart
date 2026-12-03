import 'package:flutter/foundation.dart';

/// Onde o app procura a API (spec 002, T029).
///
/// - `--dart-define=API_BASE_URL=http://HOST:8080/v1` escolhe o servidor.
/// - `--dart-define=USE_MOCK_API=true` usa o simulador em memória (sem servidor), com o modo de
///   demonstração ligado.
/// - Sem nada: na web, o mesmo host da página na porta 8080; no emulador Android, `10.0.2.2`
///   (o "localhost" do computador visto pelo emulador); nas demais plataformas, `localhost`.
abstract final class ApiConfig {
  static const _baseUrl = String.fromEnvironment('API_BASE_URL');
  static const useMock = bool.fromEnvironment('USE_MOCK_API');
  static const port = 8080;

  static String get baseUrl => _baseUrl.isNotEmpty ? _baseUrl : defaultBaseUrl();

  @visibleForTesting
  static String defaultBaseUrl({bool web = kIsWeb, TargetPlatform? platform, Uri? page}) {
    if (web) {
      final host = (page ?? Uri.base).host;
      return 'http://${host.isEmpty ? 'localhost' : host}:$port/v1';
    }
    final p = platform ?? defaultTargetPlatform;
    return p == TargetPlatform.android ? 'http://10.0.2.2:$port/v1' : 'http://localhost:$port/v1';
  }
}
