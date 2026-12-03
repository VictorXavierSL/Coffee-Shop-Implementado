import 'package:core/core.dart';

/// Protocolo do servidor da cena de login.
abstract interface class LoginServer {
  /// `POST /auth/login` por e-mail ou usuário. Lança [ApiException] em caso de erro.
  Future<User> login({required String identifier, required String password});

  /// `POST /auth/external` — Google ou Apple (**simulado** na demonstração).
  Future<User> external(AuthProvider provider);
}

class DefaultLoginServer implements LoginServer {
  DefaultLoginServer({required AuthRepository authRepository}) : _auth = authRepository;

  final AuthRepository _auth;

  @override
  Future<User> login({required String identifier, required String password}) async =>
      (await _auth.login(identifier: identifier, password: password)).user;

  @override
  Future<User> external(AuthProvider provider) async => (await _auth.external(provider)).user;
}
