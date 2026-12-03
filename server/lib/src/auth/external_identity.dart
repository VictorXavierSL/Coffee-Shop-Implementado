/// Google e Apple atrás de uma interface (005 research R6, princípio VII).
///
/// O app manda o "comprovante" (`grant`) do provedor; quem verifica é o servidor. Na
/// demonstração, o [SimulatedProvider] aceita só os comprovantes fixos `demo-google` e
/// `demo-apple`. Para o login real, outra implementação verifica o ID token do Google / o token da
/// Apple, escolhida por `EXTERNAL_AUTH=real` — o contrato e as telas não mudam.
abstract interface class ExternalIdentityProvider {
  /// A pessoa do comprovante, ou `null` se ele não vale (`401 invalid_grant`).
  Future<ExternalIdentity?> verify(String provider, String grant);
}

class ExternalIdentity {
  const ExternalIdentity({required this.provider, required this.subject, required this.email, required this.name});
  final String provider;
  final String subject;
  final String email;
  final String name;
}

/// Simulado: só as contas de demonstração Bia Google e Caio Apple (seed).
class SimulatedProvider implements ExternalIdentityProvider {
  const SimulatedProvider();

  static const grants = {
    'demo-google': ExternalIdentity(
        provider: 'google', subject: 'demo-google-bia', email: 'bia.google@coffee.dev', name: 'Bia Google'),
    'demo-apple': ExternalIdentity(
        provider: 'apple', subject: 'demo-apple-caio', email: 'caio.apple@coffee.dev', name: 'Caio Apple'),
  };

  @override
  Future<ExternalIdentity?> verify(String provider, String grant) async {
    final identity = grants[grant];
    return identity != null && identity.provider == provider ? identity : null;
  }
}

/// Lugar do login real: ainda não implementado. Com `EXTERNAL_AUTH=real` todo comprovante é
/// recusado até alguém ligar a verificação do Google e da Apple (ver `docs/SIMULACOES.md`).
class RealProviderPlaceholder implements ExternalIdentityProvider {
  const RealProviderPlaceholder();

  @override
  Future<ExternalIdentity?> verify(String provider, String grant) async => null;
}
