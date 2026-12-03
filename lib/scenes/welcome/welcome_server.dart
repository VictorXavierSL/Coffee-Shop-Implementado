import 'package:core/core.dart';

abstract interface class WelcomeServer {
  /// `POST /auth/resume` — `401 session_expired` quando a sessão venceu.
  Future<User> resume();

  /// "Trocar de conta": encerra e esquece o aparelho.
  Future<void> forget();
}

class DefaultWelcomeServer implements WelcomeServer {
  DefaultWelcomeServer({required AuthRepository authRepository}) : _auth = authRepository;
  final AuthRepository _auth;

  @override
  Future<User> resume() async => (await _auth.resume()).user;

  @override
  Future<void> forget() => _auth.logout();
}
