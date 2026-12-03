import 'package:core/core.dart';
import 'package:design_system/design_system.dart' hide CartPanelViewModel;
import 'package:design_system/design_system.dart' as ds show CartPanelViewModel;
import 'package:flutter/material.dart';

import '../../app/inter_screens/inter_screen_texts.dart';
import '../../app/safe_change_notifier.dart';
import 'cart_panel_coordinator.dart';
import 'cart_panel_server.dart';

/// Painel lateral da sacola (007 US2). O carrinho é o da conta: abre lendo o servidor e cada
/// "+"/"−" vai ao servidor pelo [CartStore] (que só espelha a resposta).
class CartPanelViewModel extends ChangeNotifier with SafeChangeNotifier {
  CartPanelViewModel({
    required CartPanelServer server,
    required CartPanelCoordinator coordinator,
    required CartStore cartStore,
  })  : _server = server,
        _coordinator = coordinator,
        _cart = cartStore {
    _cart.addListener(notifyListeners);
  }

  final CartPanelServer _server;
  final CartPanelCoordinator _coordinator;
  final CartStore _cart;

  bool _loading = true;
  bool _busy = false;
  String? _error;

  bool get isLoading => _loading;
  bool get isBusy => _busy;
  String? get error => _error;
  List<CartLine> get lines => _cart.lines;
  bool get hasAddress => _server.defaultAddress != null;

  Future<void> start() async {
    _loading = true;
    _error = null;
    notifyListeners();
    try {
      final cart = await _cart.refresh();
      // 023 R6: adicional ou leite que acabou saiu da linha.
      for (final n in cart.notices) {
        if (n.code == 'customization_removed') _coordinator.showMessage(AppMessageFactory.info(n.message));
      }
    } on ApiException catch (e) {
      _error = e.message;
    }
    _loading = false;
    notifyListeners();
  }

  Future<void> increment(String lineId) => _change(() => _cart.increment(lineId));

  /// "−" na última unidade tira a linha.
  Future<void> decrement(String lineId) => _change(() => _cart.decrement(lineId));

  Future<void> _change(Future<String?> Function() call) async {
    if (_busy) return;
    _busy = true;
    notifyListeners();
    final error = await call();
    _busy = false;
    notifyListeners();
    if (error != null) _coordinator.showMessage(AppMessageFactory.error(error));
  }

  void openCart() => _coordinator.openOrder();

  void close() => _coordinator.close();

  /// Pix da conta ainda valendo (015 US3).
  PendingPayment? get pendingPix => _cart.cart.pendingPayment;

  /// "Ver Pix": fecha o painel e abre a tela do Pix.
  void viewPix() {
    final pending = pendingPix;
    if (pending != null) _coordinator.openPix(pending.orderId);
  }

  Future<void> registerAddress() async {
    await _coordinator.openAddressForm();
    notifyListeners();
  }

  ds.CartPanelViewModel get panel => CartPanelFactory.make(
        count: _cart.count,
        lines: [
          for (final l in _cart.lines)
            CartItemTileFactory.make(
              title: l.name,
              subtitle: l.isAvailable
                  ? '${l.sizeLabel} · ${Formatters.money(l.lineTotal)}'
                  : '${l.sizeLabel} · Indisponível no momento',
              quantity: l.quantity,
              imageSource: l.imageUrl,
              onIncrement: _busy ? null : () => increment(l.lineId),
              onDecrement: _busy ? null : () => decrement(l.lineId),
              customizationSummary: l.customizationSummary,
              onEdit: _busy ? null : () => _coordinator.editLine(l),
            ),
        ],
        subtotalLabel: Formatters.money(_cart.subtotal),
        couponLabel: switch (_cart.cart.coupon) {
          final c? => '${c.label} − ${Formatters.money(c.amount)}',
          null => null,
        },
        onOpenCart: openCart,
        onClose: close,
        isLoading: _loading,
        isBusy: _busy,
        errorMessage: _error,
        onRetry: start,
        onBrowse: _coordinator.browse,
        // 015 US3: um Pix valendo vem antes do aviso de endereço.
        notice: _loading
            ? null
            : pendingPix != null
                ? InterScreenTexts.pixPending
                : !hasAddress && _cart.lines.isNotEmpty
                    ? 'Cadastre um endereço de entrega para pedir com entrega.'
                    : null,
        noticeAction: _loading
            ? null
            : pendingPix != null
                ? ActionButtonFactory.outline(label: 'Ver Pix', icon: Icons.qr_code_2_rounded, onPressed: viewPix)
                : !hasAddress && _cart.lines.isNotEmpty
                    ? ActionButtonFactory.outline(
                        label: 'Cadastrar endereço', icon: Icons.place_outlined, onPressed: registerAddress)
                    : null,
      );

  @override
  void dispose() {
    _cart.removeListener(notifyListeners);
    super.dispose();
  }
}
