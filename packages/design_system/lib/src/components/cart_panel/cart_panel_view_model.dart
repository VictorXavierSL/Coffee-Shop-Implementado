import 'package:flutter/widgets.dart';

import '../action_button/action_button_view_model.dart';
import '../cart_item_tile/cart_item_tile_view_model.dart';
import '../state_view/state_view_view_model.dart';

/// Painel lateral do carrinho (007 US2, prévia 04 "carrinho lateral"): entra pela direita,
/// mostra as linhas com o stepper, o subtotal e leva ao carrinho completo.
@immutable
class CartPanelViewModel {
  const CartPanelViewModel({
    required this.title,
    required this.lines,
    required this.subtotalLabel,
    this.couponLabel,
    required this.openCart,
    required this.close,
    this.state,
    this.notice,
    this.noticeAction,
    this.isBusy = false,
  });

  /// "Sua sacola (3)".
  final String title;
  final List<CartItemTileViewModel> lines;

  /// "R$ 29,80"
  final String subtotalLabel;

  /// 022-A: "Desconto (CAFE10) − R$ 2,98" (só o desconto; o campo fica na tela do pedido).
  final String? couponLabel;

  /// "Ver carrinho completo".
  final ActionButtonViewModel openCart;
  final ActionButtonViewModel close;

  /// Carregando, vazio ou erro (com "Tentar novamente"); `null` = mostra as linhas.
  final StateViewViewModel? state;

  /// Aviso curto no topo (ex.: "Cadastre um endereço de entrega para pedir.").
  final String? notice;
  final ActionButtonViewModel? noticeAction;

  /// Uma mudança de quantidade a caminho do servidor (barra fina no topo).
  final bool isBusy;
}
