import 'package:core/core.dart';

abstract interface class AdminDemoServer {
  /// Os 20 pedidos mais novos, para escolher em qual operar.
  Future<List<AdminOrderSummary>> recentOrders();
  Future<void> advance(String orderId);
  Future<void> settlePix(String orderId);
  Future<bool> pixExpiring(String orderId);
  Future<void> courierMark(String orderId, String mark);
  Future<void> reviewDecision(String orderId, String decision);
  Future<void> settleCancellation(String orderId);
  Future<int> sweepDeliveries();
  Future<void> publishTerms();

  /// Inter tela [code] para todas as contas de cliente e entregador (nunca para ADM).
  Future<void> forceInterScreen(String code);

  /// Restaura os dados; a sessão do ADM acaba junto.
  Future<void> resetDemo();
}

class DefaultAdminDemoServer implements AdminDemoServer {
  DefaultAdminDemoServer({required AdminRepository admin, required AuthRepository auth})
      : _admin = admin,
        _auth = auth;
  final AdminRepository _admin;
  final AuthRepository _auth;

  @override
  Future<List<AdminOrderSummary>> recentOrders() async => (await _admin.orders(filter: AdminOrderFilter.all)).items;

  @override
  Future<void> advance(String orderId) => _admin.advance(orderId);

  @override
  Future<void> settlePix(String orderId) => _admin.settlePix(orderId);

  @override
  Future<bool> pixExpiring(String orderId) => _admin.pixExpiring(orderId);

  @override
  Future<void> courierMark(String orderId, String mark) => _admin.courierMark(orderId, mark);

  @override
  Future<void> reviewDecision(String orderId, String decision) => _admin.reviewDecision(orderId, decision);

  @override
  Future<void> settleCancellation(String orderId) => _admin.settleCancellation(orderId);

  @override
  Future<int> sweepDeliveries() => _admin.sweepDeliveries();

  @override
  Future<void> publishTerms() => _admin.publishLegal('terms', 'Nova versão de demonstração.');

  @override
  Future<void> forceInterScreen(String code) => _admin.forceInterScreen(code);

  @override
  Future<void> resetDemo() async {
    await _admin.resetDemo();
    _auth.clearSession();
  }
}
