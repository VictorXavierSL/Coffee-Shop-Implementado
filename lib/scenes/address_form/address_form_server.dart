import 'package:core/core.dart';

abstract interface class AddressFormServer {
  /// `GET /cep/{cep}` — só com 8 dígitos.
  Future<CepResult> lookup(String cep);

  /// `PUT /me/address` — devolve o usuário já com o endereço.
  Future<User> save(DeliveryAddress address);

  /// `POST /me/address/locate` (014-B) — ponto provável, sem gravar.
  Future<AddressLocation> locate(DeliveryAddress address);

  /// `POST /me/address/preview` (014-B) — trajeto, distância e taxa até o pino.
  Future<RoutePreview> preview(MapPoint point);

  /// O endereço atual (para editar), se houver.
  DeliveryAddress? get current;

  /// "Sair da conta" no primeiro acesso: logout da 005 (encerra a sessão e esquece o aparelho).
  Future<void> logout();
}

class DefaultAddressFormServer implements AddressFormServer {
  DefaultAddressFormServer({required AddressRepository addressRepository, required AuthRepository authRepository})
      : _address = addressRepository,
        _auth = authRepository;

  final AddressRepository _address;
  final AuthRepository _auth;

  @override
  Future<CepResult> lookup(String cep) => _address.lookup(cep);

  @override
  Future<User> save(DeliveryAddress address) async {
    await _address.save(address);
    return _auth.currentUser!;
  }

  @override
  Future<AddressLocation> locate(DeliveryAddress address) => _address.locate(address);

  @override
  Future<RoutePreview> preview(MapPoint point) => _address.preview(point);

  @override
  DeliveryAddress? get current => _auth.currentUser?.deliveryAddress;

  @override
  Future<void> logout() => _auth.logout();
}
