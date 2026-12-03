/// Onde o app guarda o lembrete do aparelho ("conta lembrada", 005 research R1).
///
/// - Web: [CookieVault] — não guarda nada. O lembrete vai no cookie `cs_remember`
///   (`HttpOnly`, o script da página não lê), e o navegador o envia sozinho.
/// - Android/iOS: `SecureStorageVault` no app (`flutter_secure_storage`: Keystore/Keychain), com
///   o lembrete pedido no corpo (`"remember": "body"`).
///
/// O token da sessão continua só em memória (onda 1); o que sobrevive ao fechar o app é o lembrete.
abstract interface class RememberVault {
  /// `true` quando o lembrete viaja no corpo e fica guardado aqui (celular).
  bool get storesToken;

  Future<String?> read();
  Future<void> write(String token);
  Future<void> clear();
}

/// Web: o cookie `HttpOnly` faz o trabalho; nada fica legível por script.
class CookieVault implements RememberVault {
  const CookieVault();

  @override
  bool get storesToken => false;

  @override
  Future<String?> read() async => null;

  @override
  Future<void> write(String token) async {}

  @override
  Future<void> clear() async {}
}

/// Em memória (testes e simulador).
class MemoryRememberVault implements RememberVault {
  String? _token;

  @override
  bool get storesToken => true;

  @override
  Future<String?> read() async => _token;

  @override
  Future<void> write(String token) async => _token = token;

  @override
  Future<void> clear() async => _token = null;
}
