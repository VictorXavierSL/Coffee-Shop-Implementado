import 'package:core/core.dart';
import 'package:design_system/design_system.dart';
import 'package:flutter/material.dart';

import '../../app/app_navigator.dart';
import '../../app/session_expired.dart';
import '../address_form/address_form_factory.dart';
import '../card_form/card_form_factory.dart';
import '../legal_document/legal_document_factory.dart';
import '../order_detail/order_detail_factory.dart';
import '../payment_result/payment_result_factory.dart';
import '../pix_payment/pix_payment_factory.dart';
import '../product_detail/product_detail_factory.dart';

abstract interface class OrderCoordinator {
  void back();
  void goToTracking(String orderId);
  void showMessage(AppMessageViewModel message);

  /// `401 unauthorized` (spec 004 B5): apaga só a sessão (o carrinho fica) e vai ao login.
  void sessionExpired();

  /// Resultado do pagamento em tela inteira (007 US1); devolve o destino escolhido
  /// (`PaymentDestination`) ou `null`.
  Future<String?> showPaymentResult(Order order);

  /// "Voltar ao cardápio": volta à Home.
  void backToMenu();

  /// Sem endereço (FR-013): cadastro do endereço (014-A), voltando ao pedido.
  Future<void> openAddressForm();

  /// Tela do Pix (015); devolve o destino escolhido no resultado, ou `null` se saiu com o Pix
  /// ainda valendo.
  Future<String?> openPix(String orderId);

  /// "Editar" (023): os detalhes em modo edição; ao salvar, volta ao pedido.
  Future<void> editLine(CartLine line);

  /// Cadastro de cartão (011-A): devolve o cartão salvo ou `null`.
  Future<SavedCard?> addCard();

  /// Folha "Adicionar cupom" (022-A R2), refeita a cada mudança de [listenable]; termina ao fechar.
  Future<void> showCouponSheet(Listenable listenable, CouponSheetViewModel Function() build);
  void closeCouponSheet();

  /// Um cupom por pedido: trocar o atual pede confirmação.
  Future<bool> confirmCouponSwap(String current, String next);

  /// 017 FR-011: "Políticas de cancelamento e reembolso".
  void openCancellationPolicies();
}

class DefaultOrderCoordinator implements OrderCoordinator {
  @override
  void openCancellationPolicies() => AppNavigator.push<void>(LegalDocumentFactory.make(LegalType.cancellation));

  @override
  void back() => AppNavigator.pop<void>();

  @override
  void goToTracking(String orderId) => AppNavigator.replace(OrderDetailFactory.make(orderId));

  @override
  void showMessage(AppMessageViewModel message) => AppNavigator.showAppMessage(message);

  @override
  void sessionExpired() => goToLoginAfterSessionExpired();

  @override
  Future<String?> showPaymentResult(Order order) =>
      AppNavigator.push<String>(PaymentResultSceneFactory.make(order), silent: true);

  @override
  void backToMenu() => AppNavigator.backToMenu();

  @override
  Future<void> openAddressForm() => AppNavigator.push<void>(AddressFormFactory.make());

  @override
  Future<String?> openPix(String orderId) => AppNavigator.push<String>(PixPaymentFactory.make(orderId));

  @override
  Future<void> editLine(CartLine line) => AppNavigator.push<void>(ProductDetailFactory.edit(line));

  @override
  Future<SavedCard?> addCard() => AppNavigator.push<SavedCard>(CardFormFactory.make());

  BuildContext? _sheet;

  @override
  Future<void> showCouponSheet(Listenable listenable, CouponSheetViewModel Function() build) async {
    final context = AppNavigator.navigatorKey.currentContext;
    if (context == null) return;
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (sheet) {
        _sheet = sheet;
        return Padding(
          padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(sheet).bottom),
          child: ListenableBuilder(
            listenable: listenable,
            builder: (_, __) => CouponSheetComponent(viewModel: build()),
          ),
        );
      },
    );
    _sheet = null;
  }

  @override
  void closeCouponSheet() {
    final sheet = _sheet;
    if (sheet != null && sheet.mounted) Navigator.of(sheet).pop();
  }

  @override
  Future<bool> confirmCouponSwap(String current, String next) => AppNavigator.confirm(
        title: 'Trocar o cupom?',
        message: 'O pedido aceita um cupom por vez. Trocar o $current pelo $next?',
        confirmLabel: 'Trocar',
        cancelLabel: 'Manter $current',
      );
}
