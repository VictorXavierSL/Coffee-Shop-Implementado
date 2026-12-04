import 'package:core/core.dart';

abstract interface class AdminPromotionsServer {
  /// Promoções e cupons (para ligar a promoção a um cupom pelo código).
  Future<(List<AdminPromotion>, List<AdminCoupon>)> load();
  Future<AdminPromotion> save(Json body, {String? id});
}

class DefaultAdminPromotionsServer implements AdminPromotionsServer {
  DefaultAdminPromotionsServer({required AdminOperationRepository operation}) : _operation = operation;
  final AdminOperationRepository _operation;

  @override
  Future<(List<AdminPromotion>, List<AdminCoupon>)> load() async => (await _operation.promotions(), await _operation.coupons());

  @override
  Future<AdminPromotion> save(Json body, {String? id}) => _operation.savePromotion(body, id: id);
}
