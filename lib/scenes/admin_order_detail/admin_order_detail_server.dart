import 'package:core/core.dart';

abstract interface class AdminOrderDetailServer {
  /// `GET /admin/orders/{id}`: só leitura.
  Future<AdminOrder> order(String id);

  /// 028: entregadores ativos para designar.
  Future<List<AdminUserRow>> couriers();

  /// 028: `POST /admin/orders/{id}/courier`.
  Future<AdminOrder> assignCourier(String id, String courierId);
}

class DefaultAdminOrderDetailServer implements AdminOrderDetailServer {
  DefaultAdminOrderDetailServer({required AdminRepository admin, required AdminPeopleRepository people})
      : _admin = admin,
        _people = people;
  final AdminRepository _admin;
  final AdminPeopleRepository _people;

  @override
  Future<AdminOrder> order(String id) => _admin.order(id);

  @override
  Future<List<AdminUserRow>> couriers() async =>
      (await _people.couriers()).items.where((u) => u.status == AccountStatus.active).toList();

  @override
  Future<AdminOrder> assignCourier(String id, String courierId) => _admin.assignCourier(id, courierId);
}
