import 'package:core/core.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('health responde no simulador', () async {
    await HealthRepository(api: MockApiClient(latency: Duration.zero)).check();
  });

  test('clearSession apaga só a sessão', () async {
    final store = InMemorySessionStore();
    final api = MockApiClient(latency: Duration.zero);
    final auth = AuthRepository(api: AuthorizedApiClient(inner: api, sessionStore: store), sessionStore: store);
    await auth.login(identifier: MockDatabase.demoEmail, password: MockDatabase.demoPassword);
    expect(auth.hasSession, isTrue);
    auth.clearSession();
    expect(auth.hasSession, isFalse);
  });
}
