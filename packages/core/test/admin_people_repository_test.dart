import 'package:core/core.dart';
import 'package:flutter_test/flutter_test.dart';

/// 026 T007: o repositório lê o que o simulador devolve.
void main() {
  late AdminPeopleRepository repo;

  setUp(() async {
    final session = InMemorySessionStore();
    final api = AuthorizedApiClient(inner: MockApiClient(latency: Duration.zero, demoMode: true), sessionStore: session);
    await AuthRepository(api: api, sessionStore: session, vault: MemoryRememberVault())
        .login(identifier: 'admin', password: '123456');
    repo = AdminPeopleRepository(api: api);
  });

  test('lista, ficha, análise da 030, papéis e moderação', () async {
    final page = await repo.users(q: 'ana@coffee.dev');
    final ana = page.items.single;
    expect((ana.role, ana.status), (AdminRole.client, AccountStatus.active));

    final detail = await repo.user(ana.id);
    expect((detail.hasPassword, detail.orders > 0), (true, true));

    final blocked = (await repo.users(status: AccountStatus.suspended)).items;
    expect(blocked.any((u) => u.username == 'cliente_bloqueado'), isTrue);

    final review = await repo.startReview(ana.id, note: 'Conferir', password: '123456');
    expect((review.status, review.reviewNote), (AccountStatus.underReview, 'Conferir'));
    expect((await repo.endReview(ana.id, password: '123456')).status, AccountStatus.active);

    await expectLater(repo.setRole(ana.id, AdminRole.admin, password: 'errada00'), throwsA(isA<ApiException>()));

    final ratings = (await repo.ratings()).items;
    expect(ratings, isNotEmpty);
    final b = await repo.block(ratings.first.id, 'Ofensivo');
    expect((b.blocked, b.blockReason), (true, 'Ofensivo'));
    expect((await repo.unblock(ratings.first.id)).blocked, isFalse);
    expect((await repo.feature(ratings.first.id)).featured, isTrue);
  });
}
