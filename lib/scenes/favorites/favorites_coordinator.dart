import 'package:design_system/design_system.dart';

import '../../app/app_navigator.dart';
import '../../app/session_expired.dart';
import '../cart_panel/cart_panel_factory.dart';
import '../product_detail/product_detail_factory.dart';

abstract interface class FavoritesCoordinator {
  /// Voltar e "Ver cardápio" (volta à Home).
  void back();
  void goToProductDetail(String productId);
  void showMessage(AppMessageViewModel message);
  void sessionExpired();

  /// Ícone da sacola no topo (007 D-C): painel lateral do carrinho.
  void openCartPanel();
}

class DefaultFavoritesCoordinator implements FavoritesCoordinator {
  /// [exitTab]: aberto como aba da barra inferior; sair volta ao Início em vez de fechar a tela.
  DefaultFavoritesCoordinator({this.exitTab});

  final void Function()? exitTab;

  @override
  void back() => exitTab != null ? exitTab!() : AppNavigator.pop<void>();

  @override
  void goToProductDetail(String productId) => AppNavigator.push<void>(ProductDetailFactory.make(productId));

  @override
  void showMessage(AppMessageViewModel message) => AppNavigator.showAppMessage(message);

  @override
  void sessionExpired() => goToLoginAfterSessionExpired();

  @override
  void openCartPanel() => CartPanelSceneFactory.show();
}
