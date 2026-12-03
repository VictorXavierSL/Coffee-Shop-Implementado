import 'package:coffee_server/server.dart';
import 'package:test/test.dart';

void main() {
  Config read(Map<String, String> env) => Config.fromEnvironment(envFile: 'nao-existe.env', environment: env);

  test('padrões com só a senha', () {
    final c = read({'DATABASE_PASSWORD': 'x'});
    expect(c.port, 8080);
    expect(c.databaseName, 'coffee_shop');
    expect(c.sessionTtl, const Duration(hours: 24));
    expect(c.demoMode, isTrue);
    expect(c.bcryptCost, 10);
    expect(c.debugDelay, Duration.zero);
  });

  test('sem senha → erro que cita a variável', () {
    expect(() => read({}), throwsA(isA<ConfigException>().having((e) => e.message, 'msg', contains('DATABASE_PASSWORD'))));
  });

  test('número fora da faixa cita a variável e não mostra a senha', () {
    for (final env in [
      {'PORT': '70000'},
      {'SESSION_TTL_HOURS': '0'},
      {'BCRYPT_COST': '20'},
      {'SERVER_DEBUG_DELAY_MS': '9000'},
      {'DEMO_MODE': 'talvez'},
    ]) {
      expect(
        () => read({'DATABASE_PASSWORD': 'segredo-123', ...env}),
        throwsA(isA<ConfigException>()
            .having((e) => e.message, 'msg', contains(env.keys.first))
            .having((e) => e.message, 'sem segredo', isNot(contains('segredo-123')))),
      );
    }
  });
}
