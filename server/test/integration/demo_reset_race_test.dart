import 'package:coffee_server/server.dart';
import 'package:test/test.dart';

import '../support/test_db.dart';

/// 009 T026 (achado no `-Repetir 10`): o reset da demonstração e a emissão das notas do seed, que
/// roda sozinha logo depois, podiam travar um ao outro (deadlock 40P01) e o reset respondia 500.
Future<void> main() async {
  final server = await TestServer.open();
  if (server == null) {
    test('reset × emissão de notas', () {}, skip: TestServer.skipReason);
    return;
  }
  tearDownAll(server.close);

  test('reset da demonstração seguido, com a emissão das notas rodando junto → nunca falha', () async {
    final retrier = InvoiceRetrier(server.ctx);
    final seed = SeedBase(server.ctx.db, server.ctx.hasher);
    var parar = false;
    final emissao = () async {
      while (!parar) {
        await retrier.tick();
      }
    }();
    try {
      for (var i = 0; i < 25; i++) {
        await seed.reset();
      }
    } finally {
      parar = true;
      await emissao;
    }
  }, timeout: const Timeout(Duration(minutes: 3)));
}
