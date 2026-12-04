import 'package:core/core.dart';

abstract interface class AdminCouponFormServer {
  /// Cupom ([id] nulo = novo), categorias e produtos (para a compatibilidade).
  Future<(AdminCoupon?, List<AdminCategory>, List<AdminProduct>)> load(String? id);

  /// Código repetido → `409 coupon_code_taken`; cupom usado com desconto ou compatibilidade
  /// mudados → `409 coupon_locked`.
  Future<AdminCoupon> save(Json body, {String? id});
}

class DefaultAdminCouponFormServer implements AdminCouponFormServer {
  DefaultAdminCouponFormServer({required AdminOperationRepository operation}) : _operation = operation;
  final AdminOperationRepository _operation;

  @override
  Future<(AdminCoupon?, List<AdminCategory>, List<AdminProduct>)> load(String? id) async =>
      (id == null ? null : await _operation.coupon(id), await _operation.categories(), await _operation.products());

  @override
  Future<AdminCoupon> save(Json body, {String? id}) => _operation.saveCoupon(body, id: id);
}
