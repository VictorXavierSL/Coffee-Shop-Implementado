import 'package:core/core.dart';
import 'package:flutter_test/flutter_test.dart';

/// 029 T005: cliente e entregador conversam pelo repositório; o ADM lê.
void main() {
  test('conversa na rua; after traz só as novas; ADM lê', () async {
    final mock = MockApiClient(latency: Duration.zero, demoMode: true);
    Future<AuthorizedApiClient> signIn(String who) async {
      final session = InMemorySessionStore();
      final api = AuthorizedApiClient(inner: mock, sessionStore: session);
      await AuthRepository(api: api, sessionStore: session, vault: MemoryRememberVault()).login(identifier: who, password: '123456');
      return api;
    }

    final courierApi = await signIn('entregador');
    final courier = CourierRepository(api: courierApi);
    final id = (await courier.available()).first.orderId;
    await courier.take(id);
    await courier.startTrip();

    final chat = ChatRepository(api: courierApi);
    final open = await chat.thread(id, asCourier: true);
    expect((open.state, open.peerName, open.quickReplies.length), (ChatState.open, 'Pedro', 4));
    final m = await chat.send(id, body: 'Estou a 5 minutos', clientMessageId: '00000000-0000-4000-8000-0000000000aa', asCourier: true);
    expect((m.author, m.authorName), (ChatAuthor.courier, 'Carlos'));
    expect((await chat.thread(id, asCourier: true, after: m.id)).messages, isEmpty);

    final admin = ChatRepository(api: await signIn('admin'));
    expect((await admin.adminList()).items.single.orderId, id);
    expect((await admin.adminThread(id)).messages.single.body, 'Estou a 5 minutos');
  });
}
