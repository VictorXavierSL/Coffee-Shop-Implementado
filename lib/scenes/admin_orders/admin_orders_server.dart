import 'package:core/core.dart';

abstract interface class AdminOrdersServer {
  /// `GET /admin/orders`: 20 por vez.
  Future<AdminPage<AdminOrderSummary>> orders({required AdminOrderFilter filter, OrderStatus? status, String? cursor});
}

class DefaultAdminOrdersServer implements AdminOrdersServer {
  DefaultAdminOrdersServer({required AdminRepository admin}) : _admin = admin;
  final AdminRepository _admin;

  @override
  Future<AdminPage<AdminOrderSummary>> orders({required AdminOrderFilter filter, OrderStatus? status, String? cursor}) =>
      _admin.orders(filter: filter, status: status, cursor: cursor);
}
