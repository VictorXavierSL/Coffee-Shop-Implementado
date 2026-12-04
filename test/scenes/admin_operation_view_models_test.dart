import 'package:coffee_shop/app/admin_scene.dart';
import 'package:coffee_shop/app/inter_screens/inter_screen_controller.dart';
import 'package:coffee_shop/scenes/admin_categories/admin_categories_coordinator.dart';
import 'package:coffee_shop/scenes/admin_coupon_form/admin_coupon_form_coordinator.dart';
import 'package:coffee_shop/scenes/admin_coupon_form/admin_coupon_form_server.dart';
import 'package:coffee_shop/scenes/admin_coupon_form/admin_coupon_form_view_model.dart';
import 'package:coffee_shop/scenes/admin_coupons/admin_coupons_coordinator.dart';
import 'package:coffee_shop/scenes/admin_extras/admin_extras_coordinator.dart';
import 'package:coffee_shop/scenes/admin_fees/admin_fees_coordinator.dart';
import 'package:coffee_shop/scenes/admin_fees/admin_fees_server.dart';
import 'package:coffee_shop/scenes/admin_fees/admin_fees_view_model.dart';
import 'package:coffee_shop/scenes/admin_menu_items/admin_menu_items_coordinator.dart';
import 'package:coffee_shop/scenes/admin_menu_items/admin_menu_items_server.dart';
import 'package:coffee_shop/scenes/admin_menu_items/admin_menu_items_view_model.dart';
import 'package:coffee_shop/scenes/admin_product_form/admin_product_form_coordinator.dart';
import 'package:coffee_shop/scenes/admin_product_form/admin_product_form_server.dart';
import 'package:coffee_shop/scenes/admin_product_form/admin_product_form_view_model.dart';
import 'package:coffee_shop/scenes/admin_promotions/admin_promotions_coordinator.dart';
import 'package:coffee_shop/scenes/admin_promotions/admin_promotions_server.dart';
import 'package:coffee_shop/scenes/admin_promotions/admin_promotions_view_model.dart';
import 'package:coffee_shop/scenes/admin_review_detail/admin_review_detail_coordinator.dart';
import 'package:coffee_shop/scenes/admin_review_detail/admin_review_detail_server.dart';
import 'package:coffee_shop/scenes/admin_review_detail/admin_review_detail_view_model.dart';
import 'package:coffee_shop/scenes/admin_reviews/admin_reviews_coordinator.dart';
import 'package:coffee_shop/scenes/register/register_server.dart' show PickedPhoto;
import 'package:core/core.dart';
import 'package:design_system/design_system.dart';
import 'package:flutter_test/flutter_test.dart';

/// Coordenador único das cenas da 025: anota o que a cena pediu e responde as janelas.
class _Coordinator
    implements
        AdminMenuItemsCoordinator,
        AdminProductFormCoordinator,
        AdminCategoriesCoordinator,
        AdminExtrasCoordinator,
        AdminPromotionsCoordinator,
        AdminCouponsCoordinator,
        AdminCouponFormCoordinator,
        AdminFeesCoordinator,
        AdminReviewsCoordinator,
        AdminReviewDetailCoordinator {
  final events = <String>[];
  String? password = '123456';
  bool confirmAnswer = true;
  Map<String, String>? fields;
  @override
  Future<void> openChat(String orderId) async => events.add('chat:$orderId');

  @override
  void close() => events.add('close');
  @override
  void showMessage(AppMessageViewModel message) => events.add('message:${message.text}');
  @override
  void accessDenied() => events.add('access_denied');
  @override
  void sessionExpired() => events.add('session_expired');
  @override
  Future<String?> askPassword() async {
    events.add('ask_password');
    return password;
  }

  @override
  Future<bool> confirm({required String title, required String message, required String confirmLabel}) async {
    events.add('confirm:$title');
    return confirmAnswer;
  }

  @override
  Future<Map<String, String>?> editFields({required String title, required List<AdminField> fields, String saveLabel = 'Salvar'}) async {
    events.add('edit:$title');
    return this.fields;
  }

  @override
  Future<void> openProduct(String? productId) async => events.add('product:$productId');
  @override
  Future<void> openCategories() async => events.add('categories');
  @override
  Future<void> openExtras() async => events.add('extras');
  @override
  Future<void> openCoupons() async => events.add('coupons');
  @override
  Future<void> openCoupon(String? couponId) async => events.add('coupon:$couponId');
  @override
  Future<void> openReview(String orderId) async => events.add('review:$orderId');

  String? get lastMessage => events.lastWhere((e) => e.startsWith('message:'), orElse: () => '').replaceFirst('message:', '');
}

/// O formulário do produto sem a galeria: a foto vem pronta.
class _ProductServer extends DefaultAdminProductFormServer {
  _ProductServer(AdminOperationRepository operation) : super(operation: operation);
  @override
  Future<PickedPhoto?> pickPhoto() async => const PickedPhoto([0xFF, 0xD8, 0xFF, 0xE0, 1], 'image/jpeg');
}

/// 025 T015: ViewModels da operação do ADM contra o simulador (mesmas regras do servidor).
void main() {
  late MockApiClient mock;
  late AdminOperationRepository operation;
  late _Coordinator coordinator;

  setUp(() async {
    mock = MockApiClient(latency: Duration.zero, demoMode: true);
    final session = InMemorySessionStore();
    final api = AuthorizedApiClient(inner: mock, sessionStore: session);
    await AuthRepository(api: api, sessionStore: session, vault: MemoryRememberVault()).login(identifier: 'admin', password: '123456');
    operation = AdminOperationRepository(api: api);
    coordinator = _Coordinator();
  });
  tearDown(InterScreenEnvironment.reset);

  test('cardápio: lista com situação e filtro; volta do formulário recarrega', () async {
    final vm = AdminMenuItemsViewModel(server: DefaultAdminMenuItemsServer(operation: operation), coordinator: coordinator);
    await vm.load();
    expect(vm.tiles, isNotEmpty);
    expect(vm.tiles.first.statusLabel, 'Ativo');
    vm.selectFilter(ProductStatus.archived);
    expect(vm.tiles, isEmpty);
    await vm.open(null);
    expect(coordinator.events, contains('product:null'));
    vm.dispose();
  });

  test('produto novo: conferência no aparelho, prejuízo permitido, foto enviada depois de criar', () async {
    final vm = AdminProductFormViewModel(productId: null, server: _ProductServer(operation), coordinator: coordinator);
    await vm.load();
    await vm.save();
    expect(vm.errors.keys, containsAll(['name', 'sizes']));

    vm
      ..setName('Café da Casa')
      ..toggleSize('M', true)
      ..setSizePrice('M', '10,00')
      ..setSizeCost('M', '11,20');
    expect(vm.sizeRows[1].lossWarning, PriceCostRowFactory.lossText);
    await vm.pickPhoto();
    expect(vm.hasPendingPhoto, isTrue);
    await vm.save();
    expect(coordinator.events, containsAll(['message:Produto criado.', 'close']));
    final created = (await operation.products()).firstWhere((p) => p.name == 'Café da Casa');
    expect(created.sizes.single.loss, isTrue);
    expect(created.imageUrl, startsWith('/v1/product-images/'));
    vm.dispose();
  });

  test('produto: grão, índices de sabor e leite (FR-002); índice fora de 0 a 5 em meios pontos é marcado', () async {
    final vm = AdminProductFormViewModel(productId: null, server: _ProductServer(operation), coordinator: coordinator);
    await vm.load();
    expect(vm.beanChips, isNotEmpty);
    vm
      ..setName('Café com Grão')
      ..toggleSize('M', true)
      ..setSizePrice('M', '12,00')
      ..setSizeCost('M', '4,00')
      ..toggleMilk()
      ..toggleProfile();
    vm.beanChips.first.onSelected!();
    for (final k in AdminProductFormViewModel.profileKeys) {
      vm.setProfile(k, '3,5');
    }
    vm.setProfile('body', '5,3');
    await vm.save();
    expect(vm.errors['profile_body'], 'De 0 a 5, em meios pontos.');

    vm.setProfile('body', '4,5');
    await vm.save();
    final created = (await operation.products()).firstWhere((p) => p.name == 'Café com Grão');
    expect((created.beanId, created.hasMilk, created.profile?.body, created.profile?.bitterness), (vm.beanId, true, 4.5, 3.5));
    vm.dispose();
  });

  test('produto nunca vendido se exclui; vendido só se arquiva', () async {
    final fresh = await operation.createProduct({
      'categoryId': (await operation.categories()).first.id,
      'name': 'Para excluir',
      'sizes': [
        {'code': 'S', 'price': 8, 'cost': 3},
      ],
    });
    final vm = AdminProductFormViewModel(productId: fresh.id, server: _ProductServer(operation), coordinator: coordinator);
    await vm.load();
    expect(vm.removeButton!.label, 'Excluir');
    await vm.removeOrArchive();
    expect(coordinator.events, contains('message:Produto excluído.'));
    vm.dispose();

    // A Ana já comprou o Caffe Mocha no seed.
    final sold = AdminProductFormViewModel(productId: 'p_caffe_mocha', server: _ProductServer(operation), coordinator: coordinator);
    await sold.load();
    expect((sold.isSold, sold.removeButton!.label), (true, 'Arquivar'));
    await sold.removeOrArchive();
    expect((await operation.product('p_caffe_mocha')).status, ProductStatus.archived);
    sold.dispose();
  });

  test('cupom novo: código inválido marcado; compatibilidade por "e"; sem produto ativo avisa', () async {
    final vm = AdminCouponFormViewModel(couponId: null, server: DefaultAdminCouponFormServer(operation: operation), coordinator: coordinator);
    await vm.load();
    vm
      ..setCode('GRÃO')
      ..setValue('15')
      ..setRule('15% no G');
    await vm.save();
    expect(vm.errors.keys, contains('code'));

    final cold = (await operation.categories()).first.id;
    vm
      ..setCode('GRANDE15')
      ..toggleCategory(cold)
      ..toggleSize('L');
    expect(vm.compatibility.summary, contains(' e tamanhos: G'));
    vm.toggleProduct('produto_que_nao_existe');
    expect(vm.compatibility.warning, AdminCouponFormViewModel.noActiveProduct);
    vm.toggleProduct('produto_que_nao_existe');
    await vm.save();
    expect(coordinator.events, contains('message:Cupom salvo.'));
    final saved = (await operation.coupons()).firstWhere((c) => c.code == 'GRANDE15');
    expect(saved.compatibility.sizes, ['L']);
    vm.dispose();
  });

  test('cupom usado (CAFE10) fica travado: só fim e regra vão ao servidor', () async {
    final id = (await operation.coupons()).firstWhere((c) => c.code == 'CAFE10').id;
    final vm = AdminCouponFormViewModel(couponId: id, server: DefaultAdminCouponFormServer(operation: operation), coordinator: coordinator);
    await vm.load();
    expect(vm.isLocked, isTrue);
    expect(vm.usageLabel, startsWith('Usado 1 vez'));
    expect(vm.compatibility.lockedText, CompatibilityPickerFactory.lockedText);
    vm.toggleSize('L');
    expect(vm.sizes, isEmpty);
    vm.setRule('Texto novo da regra');
    expect(vm.buildBody()!.keys.toSet(), {'rule'});
    final shorter = AdminInput.date(vm.endsAt)!.subtract(const Duration(days: 1));
    vm.setEndsAt(AdminInput.dateText(shorter));
    expect(vm.buildBody()!.keys.toSet(), {'endsAt', 'rule'});
    await vm.save();
    expect(coordinator.events, contains('message:Cupom salvo.'));
    vm.dispose();
  });

  test('taxas: faixas conferidas, senha a cada salvamento, senha errada não muda nada', () async {
    final vm = AdminFeesViewModel(server: DefaultAdminFeesServer(operation: operation), coordinator: coordinator);
    await vm.load();
    expect(vm.lastChangeLabel, startsWith('Valores iniciais'));

    vm
      ..setBase('20,00')
      ..setMax('15,00');
    await vm.save();
    expect(vm.errors['max'], 'O teto não pode ser menor que a base.');
    expect(coordinator.events, isNot(contains('ask_password')));

    vm
      ..setBase('7,00')
      ..setMax('15,00')
      ..setCancellation('15');
    coordinator.password = 'errada00';
    await vm.save();
    expect(coordinator.lastMessage, AdminFeesViewModel.wrongPassword);
    expect((await operation.fees()).deliveryBase, 5);

    coordinator.password = null;
    await vm.save();
    expect((await operation.fees()).deliveryBase, 5);

    coordinator.password = '123456';
    await vm.save();
    final fees = await operation.fees();
    expect((fees.deliveryBase, fees.cancellationPercent, fees.updatedBy), (7, 15, 'admin'));
    expect(vm.lastChangeLabel, startsWith('Última mudança: @admin em '));
    vm.dispose();
  });

  test('promoção: data fora do formato e cupom inexistente não vão ao servidor', () async {
    final vm = AdminPromotionsViewModel(server: DefaultAdminPromotionsServer(operation: operation), coordinator: coordinator);
    await vm.load();
    final count = vm.promotions.length;
    Map<String, String> values({String starts = '', String coupon = ''}) =>
        {'title': 'Semana do gelado', 'tag': 'Promo', 'rule': 'Gelados G', 'startsAt': starts, 'endsAt': '', 'coupon': coupon};
    expect(vm.bodyFrom(values(starts: '31/02/2026')), isNull);
    expect(coordinator.lastMessage, 'Use datas no formato dd/mm/aaaa.');
    expect(vm.bodyFrom(values(coupon: 'NAOEXISTE')), isNull);

    coordinator.fields = values(starts: '01/12/2026', coupon: 'cafe10');
    await vm.edit(null);
    expect(vm.promotions.length, count + 1);
    vm.dispose();
  });

  test('revisão: decisão com nota; sem nota não envia; a segunda vê quem decidiu', () async {
    // Divergência pelas operações de demonstração: cliente recebeu, entregador "cliente ausente".
    final order = await _deliveredOrder(mock);
    final vm = AdminReviewDetailViewModel(
        orderId: order, server: DefaultAdminReviewDetailServer(operation: operation), coordinator: coordinator);
    await vm.load();
    expect(vm.detail!.reason, 'divergence');
    expect(vm.decisionButtons.map((b) => b.label), containsAll(['Entrega confirmada', 'Não entregue']));

    coordinator.fields = {'note': '   '};
    await vm.decide('not_delivered');
    expect(coordinator.lastMessage, 'Escreva uma nota para a decisão.');

    coordinator.fields = {'note': 'Cliente ligou: não recebeu.'};
    await vm.decide('not_delivered');
    expect(vm.detail!.isDecided, isTrue);
    expect(vm.decisionButtons, isEmpty);
    expect(vm.decisionRows.first.value, 'Não entregue');

    final second = AdminReviewDetailViewModel(
        orderId: order, server: _StaleReviewServer(DefaultAdminReviewDetailServer(operation: operation)), coordinator: coordinator);
    await second.load();
    await second.decide('confirm_delivery');
    expect(coordinator.lastMessage, startsWith('Este pedido já foi revisado por @admin às '));
    vm.dispose();
    second.dispose();
  });

  test('revisão que saiu da fila: aviso e volta', () async {
    final vm = AdminReviewDetailViewModel(
        orderId: 'ord_nao_existe', server: DefaultAdminReviewDetailServer(operation: operation), coordinator: coordinator);
    await vm.load();
    expect(coordinator.events, containsAll(['message:${AdminReviewDetailViewModel.leftQueue}', 'close']));
    vm.dispose();
  });

  test('erro de validação vira "Confira: ..." com os campos em português', () {
    const e = ApiException(statusCode: 400, code: 'validation_error', message: 'x', details: {
      'fields': [
        {'field': 'deliveryMax', 'rule': 'below_base'},
        {'field': 'name', 'rule': 'length'},
      ],
    });
    expect(AdminErrorHandling.messageFor(e), 'Confira: teto (não pode ser menor que a base), nome.');
  });
}

/// Simula o segundo ADM que abriu a tela antes da primeira decisão: o detalhe mostra o pedido
/// ainda sem decisão.
class _StaleReviewServer implements AdminReviewDetailServer {
  _StaleReviewServer(this.inner);
  final AdminReviewDetailServer inner;

  @override
  Future<ReviewDetail> review(String orderId) async {
    final d = await inner.review(orderId);
    return ReviewDetail(
        orderId: d.orderId,
        reason: d.reason,
        enteredAt: d.enteredAt,
        decisions: const ['confirm_delivery', 'not_delivered'],
        customerName: d.customerName);
  }

  @override
  Future<ReviewDetail> decide(String orderId, String decision, String note) => inner.decide(orderId, decision, note);
}

/// Pedido da Ana levado até a porta, com "Recebi meu café" e o entregador marcando "não entregue".
Future<String> _deliveredOrder(MockApiClient mock) async {
  final store = InMemorySessionStore();
  final ana = AuthorizedApiClient(inner: mock, sessionStore: store);
  await AuthRepository(api: ana, sessionStore: store, vault: MemoryRememberVault()).login(identifier: 'ana@coffee.dev', password: '123456');
  final adminStore = InMemorySessionStore();
  final adm = AuthorizedApiClient(inner: mock, sessionStore: adminStore);
  await AuthRepository(api: adm, sessionStore: adminStore, vault: MemoryRememberVault()).login(identifier: 'admin', password: '123456');
  // Corpo do pedido como na bateria de contrato (`deliverOrder`).
  final created = await ana.post(
    '/orders',
    {
      'deliveryType': 'deliver',
      'paymentMethod': 'pix',
      'address': {'title': 'Casa', 'line': 'Quadra 104 Norte, Alameda 5, Lote 10, Palmas-TO'},
      'items': [
        {'productId': 'p_americano', 'size': 'M', 'quantity': 1},
      ],
    },
    {'Idempotency-Key': 'teste-025-divergencia'},
  );
  final id = created!['id'] as String;
  for (var i = 0; i < 4; i++) {
    await adm.post('/demo/orders/$id/advance', const {});
  }
  await ana.post('/orders/$id/received', const {});
  await adm.post('/demo/orders/$id/courier', {'mark': 'absent'});
  return id;
}
