import 'package:core/core.dart';

abstract interface class PasswordServer {
  /// `POST /auth/login` com o identificador lembrado.
  Future<User> login({required String identifier, required String password});

  /// `POST /auth/external` (conta só de Google/Apple).
  Future<User> external(AuthProvider provider);
}

class DefaultPasswordServer implements PasswordServer {
  DefaultPasswordServer({required AuthRepository authRepository}) : _auth = authRepository;
  final AuthRepository _auth;

  @override
  Future<User> login({required String identifier, required String password}) async =>
      (await _auth.login(identifier: identifier, password: password)).user;

  @override
  Future<User> external(AuthProvider provider) async => (await _auth.external(provider)).user;
}
