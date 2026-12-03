import 'package:core/core.dart';

abstract interface class PromotionsServer {
  /// `GET /promotions` — só as ativas, em ordem de destaque (022-A).
  Future<List<Promotion>> promotions();

  /// `PUT /me/coupons/{code}` — "Salvar cupom" (idempotente).
  Future<AccountCoupon> save(String code);
}

class DefaultPromotionsServer implements PromotionsServer {
  DefaultPromotionsServer({required CatalogRepository catalog, required CouponRepository coupons})
      : _catalog = catalog,
        _coupons = coupons;

  final CatalogRepository _catalog;
  final CouponRepository _coupons;

  @override
  Future<List<Promotion>> promotions() => _catalog.promotions();

  @override
  Future<AccountCoupon> save(String code) => _coupons.save(code);
}
