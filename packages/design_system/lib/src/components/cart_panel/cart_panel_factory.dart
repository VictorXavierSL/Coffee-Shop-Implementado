import 'package:flutter/material.dart';

import '../action_button/action_button_factory.dart';
import '../action_button/action_button_view_model.dart';
import '../cart_item_tile/cart_item_tile_view_model.dart';
import '../state_view/state_view_factory.dart';
import 'cart_panel_view_model.dart';

abstract final class CartPanelFactory {
  static CartPanelViewModel make({
    required int count,
    required List<CartItemTileViewModel> lines,
    required String subtotalLabel,
    String? couponLabel,
    required VoidCallback onOpenCart,
    required VoidCallback onClose,
    bool isLoading = false,
    bool isBusy = false,
    String? errorMessage,
    VoidCallback? onRetry,
    VoidCallback? onBrowse,
    String? notice,
    ActionButtonViewModel? noticeAction,
  }) {
    final state = isLoading
        ? StateViewFactory.loadingCompact
        : errorMessage != null
            ? StateViewFactory.error(message: errorMessage, onRetry: onRetry)
            : lines.isEmpty
                ? StateViewFactory.empty(
                    title: 'Sua sacola está vazia',
                    message: 'Escolha um café no cardápio.',
                    actionLabel: onBrowse == null ? null : 'Ver cardápio',
                    onAction: onBrowse,
                  )
                : null;
    return CartPanelViewModel(
      title: count == 0 ? 'Sua sacola' : 'Sua sacola ($count)',
      lines: lines,
      subtotalLabel: subtotalLabel,
      couponLabel: couponLabel,
      openCart: ActionButtonFactory.primary(
        label: 'Ver carrinho completo',
        onPressed: onOpenCart,
        isEnabled: lines.isNotEmpty && !isLoading,
      ),
      close: ActionButtonFactory.ghostIcon(icon: Icons.close_rounded, semanticLabel: 'Fechar a sacola', onPressed: onClose),
      state: state,
      notice: notice,
      noticeAction: noticeAction,
      isBusy: isBusy,
    );
  }
}
