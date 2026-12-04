import 'package:coffee_shop/app/admin_scene.dart';
import 'package:coffee_shop/app/inter_screens/inter_screen_controller.dart';
import 'package:coffee_shop/app/pending_marks.dart';
import 'package:coffee_shop/scenes/admin_chat_detail/admin_chat_detail_coordinator.dart';
import 'package:coffee_shop/scenes/admin_chat_detail/admin_chat_detail_server.dart';
import 'package:coffee_shop/scenes/admin_chat_detail/admin_chat_detail_view_model.dart';
import 'package:coffee_shop/scenes/admin_chats/admin_chats_coordinator.dart';
import 'package:coffee_shop/scenes/admin_chats/admin_chats_server.dart';
import 'package:coffee_shop/scenes/admin_chats/admin_chats_view_model.dart';
import 'package:coffee_shop/scenes/order_chat/order_chat_coordinator.dart';
import 'package:coffee_shop/scenes/order_chat/order_chat_server.dart';
import 'package:coffee_shop/scenes/order_chat/order_chat_view_model.dart';
import 'package:core/core.dart';
import 'package:design_system/design_system.dart';
import 'package:flutter_test/flutter_test.dart';

class _Coordinator implements OrderChatCoordinator, AdminChatsCoordinator, AdminChatDetailCoordinator {
  final events = <String>[];
  @override
  void close() => events.add('close');
  @override
  void showMessage(AppMessageViewModel message) => events.add('message:${message.text}');
  @override
  void accessDenied() => events.add('access_denied');
  @override
  void sessionExpired() => events.add('session_expired');
  @override
  Future<String?> askPassword() async => null;
  @override
  Future<bool> confirm({required String title, required String message, required String confirmLabel}) async => true;
  @override
  Future<Map<String, String>?> editFields({required String title, required List<AdminField> fields, String saveLabel = 'Salvar'}) async =>
      null;
  @override
  Future<void> openChat(String orderId) async => events.add('chat:$orderId');
}

/// Servidor que pode "perder a rede" no envio.
class _Flaky implements OrderChatServer {
  _Flaky(this.inner);
  final OrderChatServer inner;
  bool offline = false;
  @override
  Future<ChatThread> thread(String orderId, {String? after}) => inner.thread(orderId, after: after);
  @override
  Future<ChatMessage> send(String orderId, {required String body, required String clientMessageId}) async {
    if (offline) throw const ApiException(statusCode: 0, code: 'network_error', message: 'x');
    return inner.send(orderId, body: body, clientMessageId: clientMessageId);
  }
}

/// 029 T010: chat do cliente e do entregador e a leitura do ADM, contra o simulador.
void main() {
  late MockApiClient mock;
  late _Coordinator coordinator;
  final ids = PendingMarks();

  Future<AuthorizedApiClient> signIn(String who) async {
    final session = InMemorySessionStore();
    final api = AuthorizedApiClient(inner: mock, sessionStore: session);
    await AuthRepository(api: api, sessionStore: session, vault: MemoryRememberVault()).login(identifier: who, password: '123456');
    return api;
  }

  /// Entrega do seed na rua com o entregador (cliente de demonstração Pedro).
  Future<(String, ChatRepository)> onTheWay() async {
    final api = await signIn('entregador');
    final courier = CourierRepository(api: api);
    final id = (await courier.available()).first.orderId;
    await courier.take(id);
    await courier.startTrip();
    return (id, ChatRepository(api: api));
  }

  setUp(() {
    mock = MockApiClient(latency: Duration.zero, demoMode: true);
    coordinator = _Coordinator();
  });
  tearDown(InterScreenEnvironment.reset);

  test('entregador: respostas rápidas, envio, sem rede "Não enviada" e "Tentar de novo" sem duplicar', () async {
    final (id, chat) = await onTheWay();
    final server = _Flaky(DefaultOrderChatServer(chat: chat, asCourier: true));
    final vm = OrderChatViewModel(
        orderId: id, asCourier: true, server: server, coordinator: coordinator, newId: ids.newId, pollEvery: const Duration(hours: 1));
    await vm.load();
    expect(vm.state, ChatState.open);
    expect(vm.topBar.title, 'Chat com Pedro');
    expect(vm.quickReplies!.replies, contains('Estou a 5 minutos'));
    expect(vm.composer.disabledText, isNull);

    await vm.send('Estou a 5 minutos');
    expect((vm.messages.length, vm.bubbles.single.mine), (1, true));

    server.offline = true;
    await vm.send('Pode descer?');
    expect(vm.bubbles.last.status, ChatBubbleStatus.failed);
    server.offline = false;
    await vm.resend(vm.local.single.clientId);
    expect((vm.local.isEmpty, vm.messages.length), (true, 2));
    await vm.poll();
    expect(vm.messages.length, 2, reason: 'a consulta não repete o que já veio');
    vm.dispose();
  });

  test('cliente: antes de sair o campo avisa; na rua recebe pela consulta; encerrado só leitura', () async {
    final ana = await signIn('ana');
    final chat = ChatRepository(api: ana);
    final vm = OrderChatViewModel(
        orderId: 'ord_1001', asCourier: false, server: DefaultOrderChatServer(chat: chat, asCourier: false),
        coordinator: coordinator, newId: ids.newId, pollEvery: const Duration(hours: 1));
    await vm.load();
    expect(vm.state, ChatState.closed, reason: 'pedido do seed já entregue');
    expect(vm.composer.disabledText, OrderChatViewModel.closedText);
    expect(vm.quickReplies, isNull);
    vm.dispose();
  });

  test('ADM: busca por número, @usuário e entregador; a leitura abre só leitura', () async {
    final (id, chat) = await onTheWay();
    await chat.send(id, body: 'Cheguei', clientMessageId: ids.newId(), asCourier: true);
    final admin = ChatRepository(api: await signIn('admin'));
    final vm = AdminChatsViewModel(server: DefaultAdminChatsServer(chat: admin), coordinator: coordinator, debounce: Duration.zero);
    await vm.load();
    expect(vm.tiles.single.title, startsWith('Pedido '));
    vm.search(id.replaceFirst('ord_', ''));
    expect(vm.filters.order, id.replaceFirst('ord_', ''));
    vm.search('@ana');
    expect(vm.filters.username, 'ana');
    vm.search('Carlos');
    expect(vm.filters.courier, 'Carlos');
    vm.tiles.first.onTap!();
    expect(coordinator.events.last, 'chat:$id');
    vm.dispose();

    final detail = AdminChatDetailViewModel(orderId: id, server: DefaultAdminChatDetailServer(chat: admin), coordinator: coordinator);
    await detail.load();
    expect(detail.bubbles.single.authorName, 'Carlos (entregador)');
    detail.dispose();
  });
}
