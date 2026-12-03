import 'package:core/core.dart';
import 'package:design_system/design_system.dart';

import '../../app/app_navigator.dart';
import '../address_form/address_form_factory.dart';
import '../order/order_factory.dart';
import '../order_tracking/order_tracking_factory.dart';
import '../pix_payment/pix_payment_factory.dart';
import '../product_detail/product_detail_factory.dart';

abstract interface class CartPanelCoordinator {
  /// Fecha o painel.
  void close();

  /// "Ver carrinho completo": fecha o painel e abre a tela do pedido.
  void openOrder();

  /// Sem endereço (FR-013): cadastro de endereço (014-A), voltando ao painel.
  Future<void> openAddressForm();

  /// Sacola vazia: fecha o painel (o cardápio está atrás dele).
  void browse();

  /// "Ver Pix" (015 US3): fecha o painel e abre a tela do Pix do pedido.
  void openPix(String orderId);
  void showMessage(AppMessageViewModel message);

  /// "Editar" (023): os detalhes em modo edição por cima do painel; ao salvar, volta ao painel.
  Future<void> editLine(CartLine line);
}

class DefaultCartPanelCoordinator implements CartPanelCoordinator {
  @override
  void close() => AppNavigator.pop<void>();

  @override
  void openOrder() {
    AppNavigator.pop<void>();
    AppNavigator.push<void>(OrderFactory.make());
  }

  @override
  Future<void> openAddressForm() => AppNavigator.push<void>(AddressFormFactory.make());

  @override
  void browse() => AppNavigator.pop<void>();

  @override
  void openPix(String orderId) {
    AppNavigator.pop<void>();
    AppNavigator.push<String>(PixPaymentFactory.make(orderId)).then((destination) {
      switch (destination) {
        case PaymentDestination.tracking:
          AppNavigator.push<void>(OrderTrackingFactory.make(orderId));
        case PaymentDestination.otherPayment || PaymentDestination.cart:
          AppNavigator.push<void>(OrderFactory.make());
        default:
          break;
      }
    });
  }

  @override
  void showMessage(AppMessageViewModel message) => AppNavigator.showAppMessage(message);

  @override
  Future<void> editLine(CartLine line) => AppNavigator.push<void>(ProductDetailFactory.edit(line));
}
