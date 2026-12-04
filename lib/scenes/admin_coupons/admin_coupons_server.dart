import 'package:core/core.dart';

abstract interface class AdminCouponsServer {
  Future<List<AdminCoupon>> coupons();
}

class DefaultAdminCouponsServer implements AdminCouponsServer {
  DefaultAdminCouponsServer({required AdminOperationRepository operation}) : _operation = operation;
  final AdminOperationRepository _operation;

  @override
  Future<List<AdminCoupon>> coupons() => _operation.coupons();
}
