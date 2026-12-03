import 'package:core/core.dart';

abstract interface class LaunchServer {
  /// Existe uma sessão salva (a "chave salva")?
  bool get hasSession;

  /// Confirma com a API que o token ainda vale (`GET /me`).
  Future<User> validateSession();

  /// Apaga a sessão local inválida (o lembrete do aparelho fica).
  void discardSession();

  /// `POST /auth/remembered` — a conta lembrada neste aparelho, ou `null` (005 US5).
  Future<RememberedAccount?> remembered();
}

class DefaultLaunchServer implements LaunchServer {
  DefaultLaunchServer({required AuthRepository authRepository}) : _auth = authRepository;

  final AuthRepository _auth;

  @override
  bool get hasSession => _auth.hasSession;

  @override
  Future<User> validateSession() => _auth.me();

  @override
  void discardSession() => _auth.clearSession();

  @override
  Future<RememberedAccount?> remembered() => _auth.remembered();
}
