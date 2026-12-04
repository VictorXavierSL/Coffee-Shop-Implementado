import 'package:core/core.dart';

abstract interface class AdminUsersServer {
  /// `GET /admin/users` (ou `/admin/couriers` com [couriers]): 20 por vez.
  Future<AdminUserPage> page({required bool couriers, String? q, AccountStatus? status, bool locked = false, AdminRole? role, String? cursor});
}

class DefaultAdminUsersServer implements AdminUsersServer {
  DefaultAdminUsersServer({required AdminPeopleRepository people}) : _people = people;
  final AdminPeopleRepository _people;

  @override
  Future<AdminUserPage> page({required bool couriers, String? q, AccountStatus? status, bool locked = false, AdminRole? role, String? cursor}) =>
      couriers ? _people.couriers(q: q, cursor: cursor) : _people.users(q: q, status: status, locked: locked, role: role, cursor: cursor);
}
