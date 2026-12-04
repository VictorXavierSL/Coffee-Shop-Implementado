import 'package:core/core.dart';

abstract interface class AdminOrderDetailServer {
  /// `GET /admin/orders/{id}`: só leitura.
  Future<AdminOrder> order(String id);
}

class DefaultAdminOrderDetailServer implements AdminOrderDetailServer {
  DefaultAdminOrderDetailServer({required AdminRepository admin}) : _admin = admin;
  final AdminRepository _admin;

  @override
  Future<AdminOrder> order(String id) => _admin.order(id);
}
