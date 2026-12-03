import 'network_status_stub.dart' if (dart.library.js_interop) 'network_status_web.dart' as impl;

/// Situação da rede do aparelho, sem pacote extra (spec 004, research B3).
///
/// - Web: `navigator.onLine` e o evento `online` do navegador (via `dart:js_interop`).
/// - Outras plataformas: não há sinal confiável sem pacote; a classificação fica pelo tipo de
///   falha do socket (ver [HttpApiClient]).
abstract final class NetworkStatus {
  /// `true` só quando o aparelho afirma que está sem rede.
  static bool get isOffline => impl.isOffline();

  /// Avisa quando o navegador volta a ter rede (só web; nas outras, nunca emite).
  static Stream<void> get onOnline => impl.onOnline();
}
