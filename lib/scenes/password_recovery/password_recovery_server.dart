import 'package:core/core.dart';

abstract interface class PasswordRecoveryServer {
  /// `POST /auth/password/forgot` — mesma resposta exista a conta ou não.
  Future<void> requestCode(String identifier);

  /// `POST /auth/password/reset`.
  Future<void> reset({required String identifier, required String code, required String newPassword});

  /// `GET /demo/inbox` — **simulado**: o "e-mail" mais recente da conta, ou `null`.
  Future<DemoMessage?> latestDemoMessage(String identifier);

  /// A caixa de demonstração está ligada? `403 demo_disabled` (`DEMO_MODE=false`) → `false`; o
  /// aviso some (FR-023). Outros erros não escondem o aviso.
  Future<bool> demoInboxAvailable(String identifier);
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

  @override
  Future<bool> demoInboxAvailable(String identifier) async {
    try {
      await _auth.demoInbox(identifier);
      return true;
    } on ApiException catch (e) {
      return e.code != 'demo_disabled';
    }
  }
}
