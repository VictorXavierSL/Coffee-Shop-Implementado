import 'package:core/core.dart';

abstract interface class AdminHomeServer {
  /// `GET /admin/dashboard`: os quatro índices do dia.
  Future<AdminDashboard> dashboard();

  /// `GET /admin/demo`: a aba Demonstração só aparece com o modo de demonstração ligado.
  Future<AdminDemoInfo> demoInfo();

  /// `POST /auth/logout`: encerra a sessão de ADM no servidor (FR-002a).
  Future<void> logout();
}

class DefaultAdminHomeServer implements AdminHomeServer {
  DefaultAdminHomeServer({required AdminRepository admin, required AuthRepository auth})
      : _admin = admin,
        _auth = auth;
  final AdminRepository _admin;
  final AuthRepository _auth;

  @override
  Future<AdminDashboard> dashboard() => _admin.dashboard();

  @override
  Future<AdminDemoInfo> demoInfo() => _admin.demoInfo();

  @override
  Future<void> logout() => _auth.logout();
}
