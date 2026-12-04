import 'package:core/core.dart';

abstract interface class AdminFeesServer {
  Future<Fees> fees();

  /// Senha errada ou ausente → `403 reauth_required`; muitas tentativas → `429`.
  Future<Fees> save(Fees fees, {required String password});
}

class DefaultAdminFeesServer implements AdminFeesServer {
  DefaultAdminFeesServer({required AdminOperationRepository operation}) : _operation = operation;
  final AdminOperationRepository _operation;

  @override
  Future<Fees> fees() => _operation.fees();

  @override
  Future<Fees> save(Fees fees, {required String password}) => _operation.saveFees(fees, password: password);
}
