import 'package:coffee_shop/scenes/my_cards/my_cards_coordinator.dart';
import 'package:coffee_shop/scenes/my_cards/my_cards_server.dart';
import 'package:coffee_shop/scenes/my_cards/my_cards_view_model.dart';
import 'package:core/core.dart';
import 'package:design_system/design_system.dart';
import 'package:flutter_test/flutter_test.dart';

class _Coordinator implements MyCardsCoordinator {
  final events = <String>[];
  bool confirm = true;

  @override
  Future<SavedCard?> addCard() async => null;

  @override
  Future<bool> confirmRemove(String cardLabel) async {
    events.add('ask:$cardLabel');
    return confirm;
  }

  @override
  void close() => events.add('close');

  @override
  void showMessage(AppMessageViewModel message) => events.add('message:${message.text}');

  @override
  void sessionExpired() => events.add('session_expired');
}

/// 011-B T023: contra o simulador (mesmas regras do servidor).
void main() {
  late MyCardsViewModel vm;
  late _Coordinator coordinator;

  setUp(() async {
    final session = InMemorySessionStore();
    final api = AuthorizedApiClient(inner: MockApiClient(latency: Duration.zero, demoMode: true), sessionStore: session);
    await AuthRepository(api: api, sessionStore: session).login(identifier: 'ana@coffee.dev', password: '123456');
    coordinator = _Coordinator();
    vm = MyCardsViewModel(server: DefaultMyCardsServer(repository: CardRepository(api: api)), coordinator: coordinator);
  });

  test('lista os cartões da Ana; remover pede confirmação; sem cartões, estado vazio', () async {
    await vm.load();
    expect(vm.cards, isNotEmpty);
    final first = vm.cards.first;
    expect(vm.tiles.first.title, '${first.brand.label} •••• ${first.last4}');
    coordinator.confirm = false;
    await vm.remove(first);
    expect(vm.cards, contains(first));
    coordinator.confirm = true;
    for (final c in [...vm.cards]) {
      await vm.remove(c);
    }
    expect(coordinator.events, contains('message:${MyCardsViewModel.removed}'));
    expect(vm.cards, isEmpty);
    expect(vm.contentState?.title, MyCardsViewModel.empty);
    await vm.load();
    expect(vm.cards, isEmpty);
  });
}
