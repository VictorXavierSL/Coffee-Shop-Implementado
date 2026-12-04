import 'package:core/core.dart';

abstract interface class AdminUserDetailServer {
  Future<AdminUserDetail> load(String id, {required bool courier});
  Future<void> sendPasswordReset(String id);
  Future<void> unlock(String id);
  Future<AdminUserDetail> suspend(String id, String reason, String password);
  Future<AdminUserDetail> reactivate(String id, String password);
  Future<AdminUserDetail> startReview(String id, String? note, String password);
  Future<AdminUserDetail> endReview(String id, String password);
  Future<AdminUserDetail> setRole(String id, AdminRole role, String password);
}

class DefaultAdminUserDetailServer implements AdminUserDetailServer {
  DefaultAdminUserDetailServer({required AdminPeopleRepository people}) : _people = people;
  final AdminPeopleRepository _people;

  @override
  Future<AdminUserDetail> load(String id, {required bool courier}) => courier ? _people.courier(id) : _people.user(id);
  @override
  Future<void> sendPasswordReset(String id) => _people.sendPasswordReset(id);
  @override
  Future<void> unlock(String id) => _people.unlock(id);
  @override
  Future<AdminUserDetail> suspend(String id, String reason, String password) => _people.suspend(id, reason, password: password);
  @override
  Future<AdminUserDetail> reactivate(String id, String password) => _people.reactivate(id, password: password);
  @override
  Future<AdminUserDetail> startReview(String id, String? note, String password) =>
      _people.startReview(id, note: note, password: password);
  @override
  Future<AdminUserDetail> endReview(String id, String password) => _people.endReview(id, password: password);
  @override
  Future<AdminUserDetail> setRole(String id, AdminRole role, String password) => _people.setRole(id, role, password: password);
}
