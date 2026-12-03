import 'package:core/core.dart';
import 'package:design_system/design_system.dart';
import 'package:flutter/material.dart';

import '../../app/safe_change_notifier.dart';
import '../../app/inter_screens/error_catalog.dart';
import '../../app/inter_screens/inter_screen_controller.dart';
import '../../app/inter_screens/inter_screen_priority.dart';
import '../../app/inter_screens/inter_screen_texts.dart';
import 'order_coordinator.dart';
import 'order_server.dart';

/// Área do loading compacto do resumo (recalcular, spec 004 FR-002).
const orderSummaryArea = 'summary';

class OrderViewModel extends ChangeNotifier
    with SafeChangeNotifier, InterScreenController {
  OrderViewModel({
    required OrderServer server,
    required OrderCoordinator coordinator,
    required CartStore cartStore,
  })  : _server = server,
        _coordinator = coordinator,
        _cart = cartStore,
        _address = server.defaultAddress {
    _cart.addListener(_onCartChanged);
  }

  final OrderServer _server;
  final OrderCoordinator _coordinator;
  final CartStore _cart;

  /// Na onda 1 o pedido sai sempre com Pix; a escolha da forma de pagamento é da 007.
  static const paymentMethod = PaymentMethod.pix;

  /// Chave da tentativa de compra atual: reutilizada se o toque em "Fazer pedido" se
  /// repetir (ex.: a resposta se perdeu) e trocada quando o carrinho muda (001 R11 L1).
  String? _idempotencyKey;

  DeliveryType _deliveryType = DeliveryType.deliver;
  final Address? _address;
  PriceSummary? _summary;
  String? _quoteError;
  bool _isPlacing = false;

  DeliveryType get deliveryType => _deliveryType;
  bool get isDelivery => _deliveryType == DeliveryType.deliver;
  Address? get address => _address;
  PriceSummary? get summary => _summary;
  String? get quoteError => _quoteError;
  bool get isQuoting => isCompactLoading(orderSummaryArea);
  bool get isPlacing => _isPlacing;
  bool get isEmpty => _cart.isEmpty;
  List<CartItem> get items => _cart.items;

  // ------------------------------------------------------------- ações

  Future<void> start() => _requote();

  void selectDeliveryType(int index) {
    final type = index == 0 ? DeliveryType.deliver : DeliveryType.pickUp;
    if (type == _deliveryType) return;
    _deliveryType = type;
    notifyListeners();
    _requote();
  }

  void increment(String key) => _cart.increment(key);

  void decrement(String key) => _cart.decrement(key);

  void editAddress() => _info('Edição de endereço chega na próxima versão.');

  void addNote() =>
      _info('Observações para o pedido chegam na próxima versão.');

  void openDiscounts() =>
      _info('Desconto de entrega aplicado automaticamente.');

  void choosePayment() =>
      _info('Nesta demonstração, apenas ${paymentMethod.label}.');

  Future<void> placeOrder() async {
    if (_isPlacing || _cart.isEmpty) return;
    if (isDelivery && _address == null) {
      _coordinator.showMessage(
          AppMessageFactory.error('Cadastre um endereço de entrega.'));
      return;
    }
    _isPlacing = true;
    notifyListeners();
    // Chave criada no toque em "Fazer pedido", reutilizada no "Tentar novamente" e trocada só
    // quando o carrinho muda (001 R11 L1). O envio nunca repete sozinho (isRead: false).
    final key = _idempotencyKey ??= _server.newIdempotencyKey();
    final error = await runBlocking(
      InterScreenTexts.placeOrder,
      () => _server.place(
        deliveryType: _deliveryType,
        items: _cart.items,
        paymentMethod: paymentMethod,
        idempotencyKey: key,
        address: isDelivery ? _address : null,
      ),
      _onPlaced,
      isRead: false,
      gate: InterScreenEnvironment.placeOrderGate,
    );
    _isPlacing = false;
    if (error != null) {
      _coordinator.showMessage(
          AppMessageFactory.error(ErrorCatalog.resolve(error).title));
    }
    notifyListeners();
  }

  void _onPlaced(Order order) {
    _idempotencyKey = null;
    afterRecovery(() {
      _cart.clear();
      _coordinator.goToTracking(order.id);
    });
  }

  @override
  void onInterScreenAction(InterScreenAction action) {
    switch (action) {
      case InterScreenAction.goLogin:
        _coordinator.sessionExpired();
      case InterScreenAction.goCart:
        _idempotencyKey = null; // revisar o pedido gera uma chave nova
        notifyListeners();
      case InterScreenAction.goMenu || InterScreenAction.goHome:
        _coordinator.back();
      case _:
        break;
    }
  }

  void back() => _coordinator.back();

  void _onCartChanged() {
    _idempotencyKey = null; // carrinho mudou → é outra tentativa de compra
    notifyListeners();
    _requote();
  }

  /// Recalcular o resumo: loading compacto só no resumo; o cálculo mais novo vence.
  Future<void> _requote() async {
    if (_cart.isEmpty) {
      _summary = null;
      notifyListeners();
      return;
    }
    final error = await runCompact(
      orderSummaryArea,
      () => _server.quote(deliveryType: _deliveryType, items: _cart.items),
      (PriceSummary result) {
        _summary = result;
        _quoteError = null;
        notifyListeners();
      },
    );
    if (error != null) {
      _quoteError = ErrorCatalog.resolve(error).title;
      notifyListeners();
    }
  }

  void _info(String text) =>
      _coordinator.showMessage(AppMessageFactory.info(text));

  // ------------------------------------- ViewModels dos componentes do DS

  TopBarViewModel get topBar =>
      TopBarFactory.back(title: 'Pedido', onBack: back);

  SegmentedControlViewModel get deliveryToggle =>
      SegmentedControlFactory.deliveryType(
        isDelivery: isDelivery,
        onChanged: selectDeliveryType,
      );

  ActionButtonViewModel get editAddressButton => ActionButtonFactory.outline(
        label: 'Editar endereço',
        icon: Icons.edit_outlined,
        onPressed: editAddress,
      );

  ActionButtonViewModel get addNoteButton => ActionButtonFactory.outline(
        label: 'Adicionar nota',
        icon: Icons.sticky_note_2_outlined,
        onPressed: addNote,
      );

  List<CartItemTileViewModel> get cartTiles => [
        for (final item in _cart.items)
          CartItemTileFactory.make(
            title: item.product.name,
            subtitle: '${item.product.subtitle} · ${item.sizeCode}',
            quantity: item.quantity,
            imageSource: item.product.imageUrl,
            onIncrement: () => increment(item.key),
            onDecrement: () => decrement(item.key),
          ),
      ];

  ActionTileViewModel? get discountTile {
    final label = _summary?.discountLabel;
    return label == null
        ? null
        : ActionTileFactory.discount(text: label, onTap: openDiscounts);
  }

  List<SummaryRowViewModel> get summaryRows {
    final s = _summary;
    if (s == null) return const [];
    return [
      SummaryRowFactory.line(
          label: 'Preço', value: Formatters.money(s.subtotal)),
      if (isDelivery)
        s.hasDeliveryDiscount
            ? SummaryRowFactory.discounted(
                label: 'Taxa de entrega',
                value: Formatters.money(s.deliveryFee),
                previousValue: Formatters.money(s.deliveryFeeOriginal),
              )
            : SummaryRowFactory.line(
                label: 'Taxa de entrega',
                value: Formatters.money(s.deliveryFee)),
      SummaryRowFactory.total(label: 'Total', value: Formatters.money(s.total)),
    ];
  }

  ActionTileViewModel get paymentTile => ActionTileFactory.paymentMethod(
        method: paymentMethod.label,
        amountLabel: _summary == null ? '—' : Formatters.money(_summary!.total),
        onTap: choosePayment,
      );

  ActionButtonViewModel get orderButton => ActionButtonFactory.primary(
        label: 'Fazer pedido',
        isLoading: _isPlacing,
        isEnabled: _summary != null && !isQuoting,
        onPressed: placeOrder,
      );

  StateViewViewModel get emptyState => StateViewFactory.empty(
        title: 'Sua sacola está vazia',
        message: 'Escolha um café no cardápio para fazer seu pedido.',
        actionLabel: 'Ver cardápio',
        onAction: back,
      );

  @override
  void dispose() {
    _cart.removeListener(_onCartChanged);
    super.dispose();
  }
}
