import 'package:coffee_shop/app/sound/sound_preference.dart';
import 'package:coffee_shop/scenes/profile/profile_coordinator.dart';
import 'package:coffee_shop/scenes/profile/profile_server.dart';
import 'package:coffee_shop/scenes/profile/profile_view_model.dart';
import 'package:coffee_shop/scenes/profile_edit/profile_edit_coordinator.dart';
import 'package:coffee_shop/scenes/profile_edit/profile_edit_server.dart';
import 'package:coffee_shop/scenes/profile_edit/profile_edit_view_model.dart';
import 'package:coffee_shop/scenes/register/register_server.dart' show PickedPhoto;
import 'package:core/core.dart';
import 'package:design_system/design_system.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/fakes.dart';

class _Coordinator implements ProfileCoordinator {
  final events = <String>[];
  bool confirm = true;

  @override
  Future<User?> editProfile(User user) async {
    events.add('edit');
    return null;
  }

  @override
  Future<void> openOrder(String orderId) async => events.add('order:$orderId');

  @override
  void exit(ProfileExit exit) => events.add('exit:${exit.name}');

  @override
  Future<bool> confirmLogout() async => confirm;

  @override
  void showMessage(AppMessageViewModel message) => events.add('message:${message.text}');

  @override
  void sessionExpired() => events.add('session_expired');
}

class _FailingHistory implements ProfileServer {
  bool fail = true;

  @override
  Future<User> me() async => testUser;

  @override
  Future<OrderHistoryPage> history({String? cursor}) async {
    if (fail) throw const ApiException(statusCode: 500, code: 'internal_error', message: 'x');
    return const OrderHistoryPage(items: []);
  }
}

class _EditServer implements ProfileEditServer {
  final calls = <String>[];
  ApiException? error;

  @override
  Future<User> me() async => testUser;

  @override
  Future<User> update({String? name, String? username}) async {
    calls.add('update:$name:$username');
    if (error != null) throw error!;
    return User(id: testUser.id, name: name ?? testUser.name, email: testUser.email, memberSince: testUser.memberSince,
        username: username ?? testUser.username);
  }

  @override
  Future<User> changeEmail({required String email, String? password}) async => throw error!;

  @override
  Future<void> changePassword({String? currentPassword, required String newPassword}) async {
    calls.add('password:$currentPassword');
    if (error != null) throw error!;
  }

  @override
  Future<User> uploadAvatar(PickedPhoto photo) async => testUser;

  @override
  Future<User> removeAvatar() async => testUser;

  @override
  Future<PickedPhoto?> pickPhoto({required bool camera}) async => null;
}

class _EditCoordinator implements ProfileEditCoordinator {
  final events = <String>[];
  bool discard = false;

  @override
  void close(User? user) => events.add('close:${user?.name}');

  @override
  Future<bool> confirmDiscard() async {
    events.add('ask');
    return discard;
  }

  @override
  Future<PhotoAction?> choosePhoto({required bool hasPhoto}) async => null;

  @override
  Future<bool> editAddress() async => false;

  @override
  void showMessage(AppMessageViewModel message) => events.add('message:${message.text}');

  @override
  void sessionExpired() => events.add('session_expired');
}

/// 010 T016: perfil e edição.
void main() {
  group('perfil', () {
    late ProfileViewModel vm;
    late _Coordinator coordinator;
    late String orderId;

    setUp(() async {
      final session = InMemorySessionStore();
      final api = AuthorizedApiClient(inner: MockApiClient(latency: Duration.zero, demoMode: true), sessionStore: session);
      final auth = AuthRepository(api: api, sessionStore: session);
      await auth.login(identifier: 'ana@coffee.dev', password: '123456');
      await CartRepository(api: api).add('p_flat_white');
      orderId = (await OrderRepository(api: api).checkout(
              deliveryType: DeliveryType.pickUp,
              paymentMethod: PaymentMethod.pix,
              idempotencyKey: OrderRepository.newIdempotencyKey()))
          .id;
      coordinator = _Coordinator();
      vm = ProfileViewModel(
        server: DefaultProfileServer(auth: auth, profile: ProfileRepository(api: api)),
        coordinator: coordinator,
        theme: ThemeController(),
      );
    });

    test('dados, caneca com iniciais e histórico com o pedido novo primeiro', () async {
      await vm.load();
      expect(vm.user!.username, 'ana');
      expect(vm.mug!.initials, 'AS');
      expect(vm.infoRows.map((r) => r.label), ['E-mail', 'Endereço padrão', 'Cliente desde']);
      expect(vm.orders.first.id, orderId);
      expect(vm.historyTiles.first.itemsLabel, startsWith('Flat White'));
      expect(vm.historyTiles.first.totalLabel, startsWith(r'R$ '));
      vm.historyTiles.first.onTap!();
      expect(coordinator.events, contains('order:$orderId'));
    });

    test('atalhos: Favoritos, Tema alterna na hora, Sair pede confirmação', () async {
      await vm.load();
      expect(vm.shortcuts.map((s) => s.label), ['Favoritos', 'Tema escuro', 'Sair']);
      expect(vm.shortcuts[1].trailing, 'Desligado');
      vm.shortcuts[1].onTap!();
      expect(vm.shortcuts[1].trailing, 'Ligado');
      coordinator.confirm = false;
      await vm.logout();
      expect(coordinator.events, isNot(contains('exit:logout')));
      coordinator.confirm = true;
      await vm.logout();
      vm.shortcuts.first.onTap!();
      expect(coordinator.events, containsAllInOrder(['exit:logout', 'exit:favorites']));
    });
  });

  test('012: "Sons do app" mostra Ligado/Desligado e inverte a preferência', () {
    final pref = SoundPreference(persist: false);
    final vm = ProfileViewModel(server: _FailingHistory(), coordinator: _Coordinator(), theme: ThemeController(), sounds: pref);
    String trailing() => vm.shortcuts.firstWhere((s) => s.label == 'Sons do app').trailing!;
    expect(trailing(), 'Ligado');
    vm.toggleSounds();
    expect(pref.value, isFalse);
    expect(trailing(), 'Desligado');
  });

  test('falha só no histórico: os dados continuam e o erro é compacto; vazio tem "Ver cardápio"', () async {
    final server = _FailingHistory();
    final coordinator = _Coordinator();
    final vm = ProfileViewModel(server: server, coordinator: coordinator, theme: ThemeController());
    await vm.load();
    expect(vm.user, isNotNull);
    expect(vm.historyState?.kind, StateViewKind.error);
    server.fail = false;
    await vm.retryHistory();
    expect(vm.historyState?.title, ProfileViewModel.emptyHistory);
    vm.historyState!.action!.onPressed!();
    expect(coordinator.events, contains('exit:catalog'));
  });

  group('edição', () {
    test('salva só o que mudou; usuário em uso fica no campo', () async {
      final server = _EditServer();
      final coordinator = _EditCoordinator();
      final vm = ProfileEditViewModel(user: testUser, server: server, coordinator: coordinator);
      expect(vm.hasChanges, isFalse);
      vm.onName('Ana Nova');
      await vm.save();
      expect(server.calls.last, 'update:Ana Nova:null');
      server.error = const ApiException(statusCode: 409, code: 'username_taken', message: 'x');
      vm.onUsername('davi');
      await vm.save();
      expect(vm.errorOf('username'), isNotNull);
    });

    test('senha atual errada → "Senha atual incorreta"; sair com rascunho pergunta', () async {
      final server = _EditServer()
        ..error = const ApiException(statusCode: 400, code: 'validation_error', message: 'x', details: {
          'fields': [
            {'field': 'currentPassword', 'rule': 'invalid'}
          ]
        });
      final coordinator = _EditCoordinator();
      final vm = ProfileEditViewModel(user: testUser, server: server, coordinator: coordinator);
      vm.onCurrentPassword('errada');
      vm.onNewPassword('novaSenha9');
      await vm.changePassword();
      expect(vm.errorOf('currentPassword'), ProfileEditViewModel.wrongPassword);
      vm.onName('Outro Nome');
      await vm.back();
      expect(coordinator.events, ['ask']);
      coordinator.discard = true;
      await vm.back();
      expect(coordinator.events.last, 'close:null');
    });

    test('conta Google sem senha: "Criar senha", sem pedir a atual', () async {
      final google = User(id: 'u_g', name: 'Bia Google', email: 'bia@coffee.dev', memberSince: DateTime.utc(2026),
          provider: AuthProvider.google, hasPassword: false);
      final server = _EditServer();
      final vm = ProfileEditViewModel(user: google, server: server, coordinator: _EditCoordinator());
      expect(vm.passwordTitle, 'Criar senha');
      vm.onNewPassword('cafeGoogle1');
      await vm.changePassword();
      expect(server.calls.last, 'password:null');
    });
  });
}
