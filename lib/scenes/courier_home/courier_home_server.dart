import 'package:core/core.dart';

abstract interface class CourierHomeServer {
  /// Disponíveis e minhas entregas.
  Future<(List<CourierAvailable>, List<CourierDelivery>)> load();
  Future<List<CourierDelivery>> deliveries();
  Future<CourierDelivery> take(String orderId);
  Future<void> giveBack(String orderId);
  Future<List<CourierDelivery>> startTrip();
  Future<void> sendPosition(double lat, double lng, DateTime at);
  Future<CourierDelivery> mark(String orderId, {required String markId, required CourierMarkKind kind, required DateTime at});
  Future<void> logout();
}

class DefaultCourierHomeServer implements CourierHomeServer {
  DefaultCourierHomeServer({required CourierRepository courier, required AuthRepository auth})
      : _courier = courier,
        _auth = auth;
  final CourierRepository _courier;
  final AuthRepository _auth;

  @override
  Future<(List<CourierAvailable>, List<CourierDelivery>)> load() async => (await _courier.available(), await _courier.deliveries());

  @override
  Future<List<CourierDelivery>> deliveries() => _courier.deliveries();

  @override
  Future<CourierDelivery> take(String orderId) => _courier.take(orderId);

  @override
  Future<void> giveBack(String orderId) => _courier.giveBack(orderId);

  @override
  Future<List<CourierDelivery>> startTrip() => _courier.startTrip();

  @override
  Future<void> sendPosition(double lat, double lng, DateTime at) => _courier.sendPosition(lat, lng, at);

  @override
  Future<CourierDelivery> mark(String orderId, {required String markId, required CourierMarkKind kind, required DateTime at}) =>
      _courier.mark(orderId, markId: markId, kind: kind, at: at);

  @override
  Future<void> logout() => _auth.logout();
}
