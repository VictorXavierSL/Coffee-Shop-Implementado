import 'package:core/core.dart';

abstract interface class PasswordRecoveryServer {
  /// `POST /auth/password/forgot` — mesma resposta exista a conta ou não.
  Future<void> requestCode(String identifier);

  /// `POST /auth/password/reset`.
  Future<void> reset({required String identifier, required String code, required String newPassword});

  /// `GET /demo/inbox` — **simulado**: o "e-mail" mais recente da conta, ou `null`.
  Future<DemoMessage?> latestDemoMessage(String identifier);
}

class DefaultPasswordRecoveryServer implements PasswordRecoveryServer {
  DefaultPasswordRecoveryServer({required AuthRepository authRepository}) : _auth = authRepository;
  final AuthRepository _auth;

  @override
  Future<void> requestCode(String identifier) => _auth.forgotPassword(identifier);

  @override
  Future<void> reset({required String identifier, required String code, required String newPassword}) =>
      _auth.resetPassword(identifier: identifier, code: code, newPassword: newPassword);

  @override
  Future<DemoMessage?> latestDemoMessage(String identifier) async {
    final messages = await _auth.demoInbox(identifier);
    return messages.isEmpty ? null : messages.first;
  }
}
