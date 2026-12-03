import 'package:core/core.dart';

abstract interface class TermsAcceptanceServer {
  /// Versões vigentes e o resumo do que mudou nos Termos.
  Future<({LegalVersions versions, String? changesSummary})> load();

  /// `POST /me/legal-acceptance`. `409 terms_outdated` quando saiu outra versão no meio.
  Future<User> accept(LegalVersions versions);

  /// "Sair": encerra a sessão e esquece o aparelho.
  Future<void> logout();
}

class DefaultTermsAcceptanceServer implements TermsAcceptanceServer {
  DefaultTermsAcceptanceServer({required LegalRepository legalRepository, required AuthRepository authRepository})
      : _legal = legalRepository,
        _auth = authRepository;

  final LegalRepository _legal;
  final AuthRepository _auth;

  @override
  Future<({LegalVersions versions, String? changesSummary})> load() async {
    final versions = await _legal.versions();
    final terms = await _legal.document(LegalType.terms);
    return (versions: versions, changesSummary: terms.changesSummary);
  }

  @override
  Future<User> accept(LegalVersions versions) => _legal.accept(versions);

  @override
  Future<void> logout() => _auth.logout();
}
