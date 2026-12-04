import 'dart:async';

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

/// Área do envio com Pix (015): o botão mostra o carregando, sem tela inteira.
const orderPlaceArea = 'place';

/// Tela do pedido (007): o carrinho da conta, a forma de pagamento e o envio ao banco simulado.
///
/// O app nunca calcula preço: itens e resumo vêm do servidor pelo [CartStore]. O código de
/// segurança (CVV) vive só aqui e é apagado depois de cada envio.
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

  /// Chave da tentativa de compra atual: reutilizada se o envio se repetir (ex.: a resposta se
  /// perdeu) e trocada quando o carrinho muda ou a compra termina (001 R11 L1).
  String? _idempotencyKey;

  DeliveryType _deliveryType = DeliveryType.deliver;
  Address? _address;
  PaymentMethod _method = PaymentMethod.pix;
  List<SavedCard> _cards = const [];
  String? _cardId;
  String _cvv = '';
  String? _cvvError;

  /// Muda a cada envio para o campo do CVV nascer vazio de novo.
  int _cvvGeneration = 0;

  /// Aviso no topo do resumo (ex.: `total_changed`).
  String? _notice;
  String? _cartError;
  bool _isPlacing = false;
  bool _loaded = false;

  // 022-A: folha "Adicionar cupom".
  String _couponCode = '';
  String? _couponError;
  List<AccountCoupon> _wallet = const [];
  bool _walletLoading = false;
  String? _applyingCode;

  DeliveryType get deliveryType => _deliveryType;
  bool get isDelivery => _deliveryType == DeliveryType.deliver;
  Address? get address => _address;
  PaymentMethod get paymentMethod => _method;
  bool get isCard => _method != PaymentMethod.pix;
  List<SavedCard> get cards => _cards;
  String? get selectedCardId => _cardId;
  String get cvv => _cvv;
  String? get cvvError => _cvvError;
  int get cvvGeneration => _cvvGeneration;
  String? get notice => _notice;
  PriceSummary? get summary => _cart.isEmpty ? null : _cart.cart.summary;
  String? get quoteError => _cartError;
  bool get isQuoting => isCompactLoading(orderSummaryArea);
  bool get isPlacing => _isPlacing;
  bool get isEmpty => _loaded && _cart.isEmpty;
  bool get isLoaded => _loaded;
  List<CartLine> get lines => _cart.lines;

  /// Pode tocar em "Fazer pedido": há itens, nada indisponível e, na entrega, endereço.
  bool get canPlace =>
      !_cart.isEmpty &&
      !_cart.cart.hasUnavailable &&
      (!isDelivery || _address != null) &&
      !isQuoting &&
      !hasPendingPix;

  /// 017 FR-010: aviso acima de "Fazer pedido" (entrega × retirada).
  String? get cancellationNotice {
    if (_cart.isEmpty) return null;
    final p = Formatters.percent(_cart.cart.cancellationFeePercent); // 025 FR-006: o valor configurado
    return isDelivery
        ? 'Se cancelar, a taxa de entrega não é devolvida e, depois que o preparo começar, ficam retidos $p% dos produtos.'
        : 'Se cancelar depois que o preparo começar, ficam retidos $p% dos produtos.';
  }

  void openCancellationPolicies() => _coordinator.openCancellationPolicies();

  /// Pix da conta ainda valendo (015 US3): "Ver Pix" e "Fazer pedido" desativado.
  PendingPayment? get pendingPix => _cart.cart.pendingPayment;
  bool get hasPendingPix => pendingPix != null;

  // ------------------------------------------------------------- ações

  Future<void> start() async {
    await _reload();
    _loaded = true;
    notifyListeners();
    try {
      _cards = await _server.cards();
      _cardId ??= _cards.isEmpty ? null : _cards.first.id;
      notifyListeners();
    } on ApiException {
      // Sem a lista, o cartão fica indisponível; Pix continua.
    }
  }

  void selectDeliveryType(int index) {
    final type = index == 0 ? DeliveryType.deliver : DeliveryType.pickUp;
    if (type == _deliveryType) return;
    _deliveryType = type;
    _notice = null;
    notifyListeners();
    _reload();
  }

  void selectPayment(PaymentMethod method) {
    if (method == _method) return;
    _method = method;
    _cvvError = null;
    notifyListeners();
  }

  /// Limite de cartões por conta (011-A); no limite o botão fica desativado com a explicação.
  static const cardLimit = 5;
  bool get canAddCard => _cards.length < cardLimit;
  String? get addCardHint => canAddCard ? null : InterScreenTexts.cardLimit;

  /// "Adicionar cartão" (011-A US4): abre o cadastro e volta com o cartão novo já escolhido.
  Future<void> addCard() async {
    if (!canAddCard) return;
    final card = await _coordinator.addCard();
    if (card == null) return;
    _cards = [..._cards.where((c) => c.id != card.id), card];
    _cardId = card.id;
    notifyListeners();
  }

  void selectCard(String cardId) {
    _cardId = cardId;
    notifyListeners();
  }

  void changeCvv(String value) {
    _cvv = value;
    if (_cvvError != null) {
      _cvvError = null;
      notifyListeners();
    }
  }

  Future<void> increment(String lineId) => _changeLine(() => _cart.increment(lineId));

  Future<void> decrement(String lineId) => _changeLine(() => _cart.decrement(lineId));

  Future<void> _changeLine(Future<String?> Function() call) async {
    final error = await call();
    if (error != null) _coordinator.showMessage(AppMessageFactory.error(error));
    if (error == null) _showNotices(_cart.cart);
  }

  /// Sem endereço (FR-013): cadastro (014-A); ao voltar, relê o endereço e o carrinho.
  Future<void> editAddress() async {
    await _coordinator.openAddressForm();
    _address = _server.defaultAddress;
    notifyListeners();
    await _reload();
  }

  void addNote() => _info('Observações para o pedido chegam na próxima versão.');

  void openDiscounts() => _info('Desconto de entrega aplicado automaticamente.');

  Future<void> placeOrder() async {
    if (_isPlacing || _cart.isEmpty) return;
    if (_cart.cart.hasUnavailable) {
      _coordinator.showMessage(AppMessageFactory.error(InterScreenTexts.unavailableInCart));
      return;
    }
    if (isDelivery && _address == null) {
      _coordinator.showMessage(AppMessageFactory.error('Cadastre um endereço de entrega.'));
      return;
    }
    if (isCard) {
      if (_cardId == null) {
        _coordinator.showMessage(AppMessageFactory.error(
            _cards.isEmpty ? InterScreenTexts.noSavedCard : InterScreenTexts.chooseCard));
        return;
      }
      // Só dígitos, 3 ou 4 (erro no campo antes de enviar, US3).
      if (!RegExp(r'^[0-9]{3,4}$').hasMatch(_cvv)) {
        _cvvError = InterScreenTexts.cvvInvalid;
        notifyListeners();
        return;
      }
    }
    _isPlacing = true;
    _notice = null;
    notifyListeners();
    // A chave nasce no toque em "Fazer pedido" e vale para as repetições desta tentativa.
    final key = _idempotencyKey ??= _server.newIdempotencyKey();
    if (!isCard) {
      await _placePix(key);
      return;
    }
    final cvv = _cvv;
    final error = await runBlocking(
      InterScreenTexts.processingPayment,
      () => _server.checkout(
        deliveryType: _deliveryType,
        paymentMethod: _method,
        idempotencyKey: key,
        expectedTotal: _cart.cart.summary.total,
        address: isDelivery ? _address : null,
        savedCardId: isCard ? _cardId : null,
        cvv: isCard ? cvv : null,
      ),
      _onResult,
      isRead: false,
      gate: InterScreenEnvironment.placeOrderGate,
    );
    // O CVV nunca fica guardado depois do envio (FR-012).
    _cvv = '';
    _cvvGeneration++;
    _isPlacing = false;
    if (error != null) _onError(error);
    notifyListeners();
  }

  /// Pix (015 FR-012): sem o loading de tela inteira nem a espera do banco; o pedido volta na
  /// hora com a cobrança e a tela do Pix é a própria espera.
  Future<void> _placePix(String key) async {
    final error = await runCompact(
      orderPlaceArea,
      () => _server.checkout(
        deliveryType: _deliveryType,
        paymentMethod: _method,
        idempotencyKey: key,
        expectedTotal: _cart.cart.summary.total,
        address: isDelivery ? _address : null,
      ),
      (Order order) {
        _idempotencyKey = null;
        // Se houve repetição (sem internet), só depois de a inter tela sair.
        afterRecovery(() => _openPix(order.id));
      },
    );
    _isPlacing = false;
    if (error != null) _onError(error);
    notifyListeners();
  }

  /// "Ver Pix" (US3): volta à tela do Pix que ainda vale.
  void viewPix() {
    final pending = pendingPix;
    if (pending != null) _openPix(pending.orderId);
  }

  Future<void> _openPix(String orderId) async {
    final destination = await _coordinator.openPix(orderId);
    if (isDisposed) return;
    // O servidor já tirou do carrinho o que foi pago (ou manteve tudo): relê.
    await _reload();
    if (isDisposed) return;
    switch (destination) {
      case PaymentDestination.tracking:
        _coordinator.goToTracking(orderId);
      case PaymentDestination.menu:
        _coordinator.backToMenu();
      default:
        // Outra forma, carrinho ou saiu com o Pix valendo: fica no pedido.
        notifyListeners();
    }
  }

  void _onError(ApiException error) {
    switch (error.code) {
      case 'pending_payment':
        _reload();
        _coordinator.showMessage(AppMessageFactory.error(InterScreenTexts.pixPending));
      case 'total_changed':
        // O servidor manda o carrinho com os valores novos: mostra e pede a confirmação de novo.
        final cart = error.details?['cart'];
        if (cart is Map<String, dynamic>) _showNotices(_cart.apply(Cart.fromJson(cart)));
        _notice = InterScreenTexts.totalChanged;
        _idempotencyKey = null;
      case 'card_not_found':
        _cardId = null;
        _coordinator.showMessage(AppMessageFactory.error(InterScreenTexts.cardNotFound));
        _server.cards().then((list) {
          _cards = list;
          notifyListeners();
        }, onError: (Object _) {});
      case 'coupon_already_used':
        // 022-A R7: o cupom ficou reservado em outro pedido; o carrinho relido mostra o estado.
        _reload();
        _coordinator.showMessage(AppMessageFactory.error(error.message));
      case 'empty_cart':
        _reload();
        _coordinator.showMessage(AppMessageFactory.error(InterScreenTexts.emptyCart));
      default:
        _coordinator.showMessage(AppMessageFactory.error(ErrorCatalog.resolve(error).title));
    }
  }

  void _onResult(Order order) {
    _idempotencyKey = null; // a compra terminou: a próxima é outra tentativa
    final approved = order.payment?.status != PaymentStatus.declined && order.payment?.status != PaymentStatus.refunded;
    // Só depois de a inter tela sair (se houve repetição): aprovado → o servidor já esvaziou o
    // carrinho; recusado ou estornado → continua salvo.
    afterRecovery(() async {
      if (approved) {
        _cart.clear();
      } else {
        _reload();
      }
      final destination = await _coordinator.showPaymentResult(order);
      if (isDisposed) return;
      switch (destination) {
        case PaymentDestination.tracking:
          _coordinator.goToTracking(order.id);
        case PaymentDestination.menu:
          _coordinator.backToMenu();
        case PaymentDestination.otherPayment:
          // Fica no pedido para escolher outra forma.
          notifyListeners();
        default:
          if (approved) _coordinator.backToMenu();
      }
    });
  }

  @override
  void onInterScreenAction(InterScreenAction action) {
    switch (action) {
      case InterScreenAction.goLogin:
        _coordinator.sessionExpired();
      case InterScreenAction.goCart:
        _idempotencyKey = null; // revisar o pedido gera uma chave nova
        _reload();
      case InterScreenAction.goMenu || InterScreenAction.goHome:
        _coordinator.backToMenu();
      case _:
        break;
    }
  }

  void back() => _coordinator.back();

  void _onCartChanged() {
    _idempotencyKey = null; // carrinho mudou → é outra tentativa de compra
    notifyListeners();
  }

  /// Aviso do servidor de adicional ou leite que acabou (023 R6): mensagem curta.
  void _showNotices(Cart cart) {
    for (final n in cart.notices) {
      // 022-A R6: o cupom que deixou de valer também vem como aviso.
      if (n.code == 'customization_removed' || n.code == 'coupon_removed') {
        _coordinator.showMessage(AppMessageFactory.info(n.message));
      }
    }
  }

  /// Relê o carrinho do servidor (troca de entrega/retirada, volta de outra tela): loading
  /// compacto só no resumo; a leitura mais nova vence.
  Future<void> _reload() async {
    final error = await runCompact(
      orderSummaryArea,
      () => _cart.refresh(deliveryType: _deliveryType),
      (Cart cart) {
        _cartError = null;
        _showNotices(cart);
        notifyListeners();
      },
    );
    if (error != null) {
      _cartError = ErrorCatalog.resolve(error).title;
      notifyListeners();
    }
  }

  void _info(String text) => _coordinator.showMessage(AppMessageFactory.info(text));

  // ------------------------------------------------------------ cupom (022-A)

  AppliedCoupon? get coupon => summary?.coupon;
  String? get couponError => _couponError;

  /// "Adicionar cupom": a folha com o campo e "Seus cupons" (R2).
  Future<void> openCoupons() async {
    _couponCode = '';
    _couponError = null;
    _walletLoading = true;
    notifyListeners();
    unawaited(_loadWallet());
    await _coordinator.showCouponSheet(this, () => couponSheet);
  }

  Future<void> _loadWallet() async {
    try {
      _wallet = await _server.wallet();
    } on ApiException catch (e) {
      if (e.statusCode == 401) return _coordinator.sessionExpired();
      _wallet = const [];
    } catch (_) {
      _wallet = const [];
    }
    _walletLoading = false;
    notifyListeners();
  }

  void changeCouponCode(String value) {
    _couponCode = value;
    _couponError = null;
    notifyListeners();
  }

  /// "Aplicar" (o código digitado) ou "Usar" ([code] da carteira). Trocar o atual pede confirmação.
  Future<void> applyCoupon([String? code]) async {
    final next = (code ?? _couponCode).replaceAll(RegExp(r'\s+'), '').toUpperCase();
    if (next.isEmpty || _applyingCode != null) return;
    final current = coupon?.code;
    if (current != null && current != next && !await _coordinator.confirmCouponSwap(current, next)) return;
    _applyingCode = next;
    _couponError = null;
    notifyListeners();
    try {
      final cart = _cart.apply(await _server.applyCoupon(next, deliveryType: _deliveryType));
      _couponCode = '';
      _coordinator.closeCouponSheet();
      _coordinator.showMessage(AppMessageFactory.success('Cupom ${cart.coupon?.code ?? next} aplicado.'));
    } on ApiException catch (e) {
      if (e.statusCode == 401) {
        _coordinator.closeCouponSheet();
        _coordinator.sessionExpired();
      } else {
        _couponError = switch (e.code) {
          'validation_error' => InterScreenTexts.couponInvalid,
          'too_many_attempts' => InterScreenTexts.couponLocked,
          final c when c.startsWith('coupon_') => e.message,
          _ => ErrorCatalog.resolve(e).title,
        };
      }
    } catch (_) {
      _couponError = InterScreenTexts.couponFailed;
    } finally {
      _applyingCode = null;
      notifyListeners();
    }
  }

  Future<void> removeCoupon() async {
    try {
      _cart.apply(await _server.removeCoupon(deliveryType: _deliveryType));
      _info('Cupom removido.');
    } on ApiException catch (e) {
      if (e.statusCode == 401) return _coordinator.sessionExpired();
      _coordinator.showMessage(AppMessageFactory.error(ErrorCatalog.resolve(e).title));
    } catch (_) {
      _coordinator.showMessage(AppMessageFactory.error(InterScreenTexts.couponFailed));
    }
  }

  CouponSheetViewModel get couponSheet => CouponSheetFactory.make(
        coupons: [for (final c in _wallet) (code: c.code, rule: c.rule, expiresAt: c.expiresAt)],
        code: _couponCode,
        errorText: _couponError,
        appliedCode: coupon?.code,
        applyingCode: _applyingCode,
        isLoadingWallet: _walletLoading,
        onCodeChanged: changeCouponCode,
        onApply: applyCoupon,
        onUse: applyCoupon,
        now: DateTime.now(),
      );

  ActionButtonViewModel get couponButton =>
      ActionButtonFactory.outline(label: coupon == null ? 'Adicionar cupom' : 'Trocar cupom', onPressed: openCoupons);

  ActionButtonViewModel? get removeCouponButton =>
      coupon == null ? null : ActionButtonFactory.outline(label: 'Remover cupom', onPressed: removeCoupon);

  // ------------------------------------- ViewModels dos componentes do DS

  TopBarViewModel get topBar => TopBarFactory.back(title: 'Pedido', onBack: back);

  SegmentedControlViewModel get deliveryToggle => SegmentedControlFactory.deliveryType(
        isDelivery: isDelivery,
        onChanged: selectDeliveryType,
      );

  /// 014-B: com o ponto pendente, o botão leva ao passo do mapa (e volta ao pedido).
  bool get addressPointPending => isDelivery && _address != null && _server.addressPointPending;

  ActionButtonViewModel get editAddressButton => ActionButtonFactory.outline(
        label: _address == null
            ? 'Cadastrar endereço'
            : addressPointPending
                ? 'Confirme o ponto no mapa'
                : 'Editar endereço',
        icon: _address == null
            ? Icons.place_outlined
            : addressPointPending
                ? Icons.map_outlined
                : Icons.edit_outlined,
        onPressed: editAddress,
      );

  ActionButtonViewModel get addNoteButton => ActionButtonFactory.outline(
        label: 'Adicionar nota',
        icon: Icons.sticky_note_2_outlined,
        onPressed: addNote,
      );

  List<CartItemTileViewModel> get cartTiles => [
        for (final l in _cart.lines)
          CartItemTileFactory.make(
            title: l.name,
            subtitle: l.isAvailable
                ? '${l.sizeLabel} · ${Formatters.money(l.unitPrice)}'
                : '${l.sizeLabel} · Indisponível no momento',
            quantity: l.quantity,
            imageSource: l.imageUrl,
            onIncrement: () => increment(l.lineId),
            onDecrement: () => decrement(l.lineId),
            customizationSummary: l.customizationSummary,
            onEdit: () => _coordinator.editLine(l),
          ),
      ];

  ActionTileViewModel? get discountTile {
    final label = summary?.discountLabel;
    return label == null ? null : ActionTileFactory.discount(text: label, onTap: openDiscounts);
  }

  List<SummaryRowViewModel> get summaryRows {
    final s = summary;
    if (s == null) return const [];
    return [
      SummaryRowFactory.line(label: 'Preço', value: Formatters.money(s.subtotal)),
      if (isDelivery)
        s.hasDeliveryDiscount
            ? SummaryRowFactory.discounted(
                label: 'Taxa de entrega',
                value: Formatters.money(s.deliveryFee),
                previousValue: Formatters.money(s.deliveryFeeOriginal),
              )
            : SummaryRowFactory.line(label: 'Taxa de entrega', value: Formatters.money(s.deliveryFee)),
      // 022-A: "Desconto (CAFE10) − R$ 2,98" (só sobre os produtos).
      if (s.coupon != null) SummaryRowFactory.line(label: s.coupon!.label, value: '− ${Formatters.money(s.coupon!.amount)}'),
      SummaryRowFactory.total(label: 'Total', value: Formatters.money(s.total)),
    ];
  }

  /// Pix, crédito e débito (sem dinheiro, 007 US3).
  List<PaymentMethodTileViewModel> get paymentTiles => [
        PaymentMethodTileFactory.pix(
            isSelected: _method == PaymentMethod.pix, onTap: () => selectPayment(PaymentMethod.pix)),
        PaymentMethodTileFactory.credit(
            isSelected: _method == PaymentMethod.credit, onTap: () => selectPayment(PaymentMethod.credit)),
        PaymentMethodTileFactory.debit(
            isSelected: _method == PaymentMethod.debit, onTap: () => selectPayment(PaymentMethod.debit)),
      ];

  /// Cartões salvos (só com crédito ou débito).
  List<PaymentMethodTileViewModel> get cardTiles => [
        if (isCard)
          for (final c in _cards)
            PaymentMethodTileFactory.savedCard(
              label: c.label,
              holderAndExpiry: '${c.holderName} · ${c.expiry}',
              isSelected: c.id == _cardId,
              onTap: () => selectCard(c.id),
            ),
      ];

  ActionButtonViewModel get addCardButton =>
      ActionButtonFactory.outline(label: 'Adicionar cartão', onPressed: canAddCard ? addCard : null);

  AppTextFieldViewModel get cvvField => AppTextFieldFactory.number(
        label: 'Código de segurança (CVV)',
        hint: '3 ou 4 números do verso',
        errorText: _cvvError,
        onChanged: changeCvv,
      );

  ActionButtonViewModel get orderButton => ActionButtonFactory.primary(
        label: summary == null ? 'Fazer pedido' : 'Fazer pedido · ${Formatters.money(summary!.total)}',
        isLoading: _isPlacing,
        isEnabled: canPlace,
        onPressed: placeOrder,
      );

  StateViewViewModel get emptyState => StateViewFactory.empty(
        title: 'Sua sacola está vazia',
        message: 'Escolha um café no cardápio para fazer seu pedido.',
        actionLabel: 'Ver cardápio',
        onAction: _coordinator.backToMenu,
      );

  @override
  void dispose() {
    _cart.removeListener(_onCartChanged);
    super.dispose();
  }
}
