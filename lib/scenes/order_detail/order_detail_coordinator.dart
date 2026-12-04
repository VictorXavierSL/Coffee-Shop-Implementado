import 'package:core/core.dart';
import 'package:design_system/design_system.dart';

import '../../app/app_navigator.dart';
import '../../app/session_expired.dart';
import '../home/home_factory.dart';
import '../legal_document/legal_document_factory.dart';
import '../order_chat/order_chat_factory.dart';
import '../order_rating/order_rating_factory.dart';
import '../order_tracking/order_tracking_factory.dart';

abstract interface class OrderDetailCoordinator {
  void goToHome();

  /// "Acompanhar pedido" → mapa da 008; volta ao detalhamento.
  Future<void> openMap(String orderId);
  void showMessage(AppMessageViewModel message);
  void sessionExpired();

  /// 017: janela "Cancelar pedido?" com a prévia; `true` = "Sim, cancelar".
  Future<bool> confirmCancel(String message);

  /// 017: "Políticas de cancelamento e reembolso".
  void openPolicies();

  /// "Voltar ao cardápio" da tela do cancelamento.
  void backToMenu();

  /// 019: "Avaliar pedido"; volta ao detalhamento.
  Future<void> openRating(String orderId);

  /// 029: chat da entrega com o entregador.
  Future<void> openChat(String orderId);
}

class DefaultOrderDetailCoordinator implements OrderDetailCoordinator {
  @override
  void goToHome() => AppNavigator.resetTo(HomeFactory.make());

  @override
  Future<void> openMap(String orderId) => AppNavigator.push<void>(OrderTrackingFactory.make(orderId));

  @override
  void showMessage(AppMessageViewModel message) => AppNavigator.showAppMessage(message);

  @override
  void sessionExpired() => goToLoginAfterSessionExpired();

  @override
  Future<bool> confirmCancel(String message) => AppNavigator.confirm(
        title: 'Cancelar pedido?',
        message: message,
        confirmLabel: 'Sim, cancelar',
        cancelLabel: 'Manter pedido',
      );

  @override
  void openPolicies() => AppNavigator.push<void>(LegalDocumentFactory.make(LegalType.cancellation));

  @override
  void backToMenu() => AppNavigator.backToMenu();

  @override
  Future<void> openRating(String orderId) => AppNavigator.push<void>(OrderRatingFactory.make(orderId));

  @override
  Future<void> openChat(String orderId) => AppNavigator.push<void>(OrderChatFactory.make(orderId));
}
