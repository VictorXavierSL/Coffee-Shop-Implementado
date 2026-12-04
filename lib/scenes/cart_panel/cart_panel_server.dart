import 'package:core/core.dart';

abstract interface class CartPanelServer {
  /// Endereço de entrega da conta (014-A); `null` = ainda não cadastrado.
  Address? get defaultAddress;
}

class DefaultCartPanelServer implements CartPanelServer {
  DefaultCartPanelServer({required AuthRepository authRepository}) : _auth = authRepository;

  final AuthRepository _auth;

  @override
  Address? get defaultAddress => _auth.currentUser?.address;
}
