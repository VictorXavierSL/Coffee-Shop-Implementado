import 'package:core/core.dart';

abstract interface class AdminAuditServer {
  /// `GET /admin/audit`: mais novo primeiro, 20 por vez.
  Future<AdminPage<AuditEntry>> audit({DateTime? from, String? adminId, String? type, String? cursor});

  /// Id da conta ADM desta sessão (filtro "Só as minhas").
  String? get myId;
}

class DefaultAdminAuditServer implements AdminAuditServer {
  DefaultAdminAuditServer({required AdminRepository admin, required SessionStore session})
      : _admin = admin,
        _session = session;
  final AdminRepository _admin;
  final SessionStore _session;

  @override
  Future<AdminPage<AuditEntry>> audit({DateTime? from, String? adminId, String? type, String? cursor}) =>
      _admin.audit(from: from, adminId: adminId, type: type, cursor: cursor);

  @override
  String? get myId => _session.user?.id;
}
