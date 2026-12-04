import 'package:core/core.dart';

abstract interface class MyCouponsServer {
  /// `GET /me/coupons` (1.5.0): disponíveis e histórico.
  Future<({List<AccountCoupon> available, List<CouponHistoryItem> history})> mine();

  /// `PUT /me/cart/coupon` e atualiza o carrinho do app.
  Future<void> useInCart(String code);
}

class DefaultMyCouponsServer implements MyCouponsServer {
  DefaultMyCouponsServer({required CouponRepository coupons, required CartStore cart})
      : _coupons = coupons,
        _cart = cart;
  final CouponRepository _coupons;
  final CartStore _cart;

  @override
  Future<({List<AccountCoupon> available, List<CouponHistoryItem> history})> mine() => _coupons.mine();

  @override
  Future<void> useInCart(String code) async {
    await _coupons.apply(code);
    await _cart.refresh();
  }
}
