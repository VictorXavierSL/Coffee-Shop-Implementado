import 'package:coffee_shop/app/admin_scene.dart';
import 'package:coffee_shop/app/inter_screens/inter_screen_controller.dart';
import 'package:coffee_shop/scenes/admin_ratings/admin_ratings_coordinator.dart';
import 'package:coffee_shop/scenes/admin_ratings/admin_ratings_server.dart';
import 'package:coffee_shop/scenes/admin_ratings/admin_ratings_view_model.dart';
import 'package:coffee_shop/scenes/admin_user_detail/admin_user_detail_coordinator.dart';
import 'package:coffee_shop/scenes/admin_user_detail/admin_user_detail_server.dart';
import 'package:coffee_shop/scenes/admin_user_detail/admin_user_detail_view_model.dart';
import 'package:coffee_shop/scenes/admin_users/admin_users_coordinator.dart';
import 'package:coffee_shop/scenes/admin_users/admin_users_server.dart';
import 'package:coffee_shop/scenes/admin_users/admin_users_view_model.dart';
import 'package:core/core.dart';
import 'package:design_system/design_system.dart';
import 'package:flutter_test/flutter_test.dart';

/// Coordenador único das cenas da 026: anota o que a cena pediu e responde as janelas.
class _Coordinator implements AdminUsersCoordinator, AdminUserDetailCoordinator, AdminRatingsCoordinator {
  final events = <String>[];
  String? password = '123456';
  bool confirmAnswer = true;
  Map<String, String>? fields;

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
  Future<bool> confirm({required String title, required String message, required String confirmLabel}) async => confirmAnswer;
  @override
  Future<Map<String, String>?> editFields({required String title, required List<AdminField> fields, String saveLabel = 'Salvar'}) async =>
      this.fields;
  @override
  Future<void> openUser(String id, {required bool courier}) async => events.add('user:$id:$courier');

  String get lastMessage => events.lastWhere((e) => e.startsWith('message:'), orElse: () => '').replaceFirst('message:', '');
}

/// 026 T013: ViewModels de pessoas e moderação contra o simulador (mesmas regras do servidor).
void main() {
  late MockApiClient mock;
  late AdminPeopleRepository people;
  late _Coordinator coordinator;

  setUp(() async {
    mock = MockApiClient(latency: Duration.zero, demoMode: true);
    final session = InMemorySessionStore();
    final api = AuthorizedApiClient(inner: mock, sessionStore: session);
    await AuthRepository(api: api, sessionStore: session, vault: MemoryRememberVault()).login(identifier: 'admin', password: '123456');
    people = AdminPeopleRepository(api: api);
    coordinator = _Coordinator();
  });
  tearDown(InterScreenEnvironment.reset);

  Future<String> anaId() async => (await people.users(q: 'ana@coffee.dev')).items.single.id;

  test('usuários: busca, filtro "Em análise" e abrir a ficha', () async {
    final vm = AdminUsersViewModel(
        couriers: false, server: DefaultAdminUsersServer(people: people), coordinator: coordinator, debounce: Duration.zero);
    await vm.load();
    expect(vm.tiles, isNotEmpty);
    await vm.selectFilter(UserFilter.underReview);
    expect(vm.rows.map((r) => r.username), contains('cliente_analise'));
    await vm.selectFilter(UserFilter.all);
    vm.search('%');
    await Future<void>.delayed(Duration.zero);
    await Future<void>.delayed(const Duration(milliseconds: 10));
    expect(vm.rows, isEmpty, reason: 'curinga como texto');
    await vm.open('u_x');
    expect(coordinator.events, contains('user:u_x:false'));
    vm.dispose();
  });

  test('entregadores: lista separada, sem o filtro ADM', () async {
    final vm = AdminUsersViewModel(couriers: true, server: DefaultAdminUsersServer(people: people), coordinator: coordinator);
    await vm.load();
    expect(vm.filterChips.map((c) => c.label), isNot(contains('ADM')));
    expect(vm.topBar.title, 'Entregadores');
    vm.dispose();
  });

  test('ficha: análise da 030 com nota e senha; senha errada não muda; encerrar volta a ativa', () async {
    final vm = AdminUserDetailViewModel(
        userId: await anaId(), courier: false, server: DefaultAdminUserDetailServer(people: people), coordinator: coordinator);
    await vm.load();
    expect(vm.actions.map((a) => a.label), containsAll(['Suspender', 'Colocar em análise', 'Tornar ADM']));

    coordinator
      ..fields = {'note': 'Conferir cupons'}
      ..password = 'errada00';
    await vm.startReview();
    expect(coordinator.lastMessage, AdminUserDetailViewModel.wrongPassword);
    expect(vm.user!.status, AccountStatus.active);

    coordinator.password = '123456';
    await vm.startReview();
    expect((vm.user!.status, vm.user!.reviewNote), (AccountStatus.underReview, 'Conferir cupons'));
    expect(vm.actions.map((a) => a.label), contains('Encerrar análise'));
    await vm.endReview();
    expect(vm.user!.status, AccountStatus.active);
    vm.dispose();
  });

  test('ficha: suspender sem motivo não pede a senha nem vai ao servidor', () async {
    final vm = AdminUserDetailViewModel(
        userId: await anaId(), courier: false, server: DefaultAdminUserDetailServer(people: people), coordinator: coordinator);
    await vm.load();
    coordinator.fields = {'reason': '  '};
    await vm.suspend();
    expect(coordinator.lastMessage, 'Escreva o motivo da suspensão.');
    expect(coordinator.events, isNot(contains('ask_password')));
    vm.dispose();
  });

  test('ficha de ADM: não mostra Suspender; remover o último ADM recusa', () async {
    final adminId = (await people.users(q: 'admin@coffee.dev')).items.single.id;
    final vm = AdminUserDetailViewModel(
        userId: adminId, courier: false, server: DefaultAdminUserDetailServer(people: people), coordinator: coordinator);
    await vm.load();
    expect(vm.actions.map((a) => a.label), isNot(contains('Suspender')));
    await vm.setRole(AdminRole.client);
    expect(coordinator.lastMessage, 'É preciso manter ao menos uma conta de administrador ativa.');
    vm.dispose();
  });

  test('avaliações: bloquear com motivo, desbloquear, destacar e o filtro Bloqueadas', () async {
    final vm = AdminRatingsViewModel(server: DefaultAdminRatingsServer(people: people), coordinator: coordinator);
    await vm.load();
    final first = vm.items.first;
    coordinator.fields = {'reason': 'Ofensivo'};
    await vm.block(first);
    await vm.selectFilter(RatingFilter.blocked);
    expect(vm.items.single.id, first.id);
    expect(vm.tiles.single.blockReason, 'Motivo interno: Ofensivo');
    await vm.unblock(vm.items.single);
    expect(vm.items, isEmpty);
    await vm.selectFilter(RatingFilter.all);
    await vm.feature(vm.items.first);
    expect(vm.items.first.featured, isTrue);
    vm.dispose();
  });
}
