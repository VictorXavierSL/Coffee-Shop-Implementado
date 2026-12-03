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

  test('variáveis da onda 2: padrões', () {
    final c = read({'DATABASE_PASSWORD': 'x'});
    expect(c.rememberTtl, const Duration(days: 30));
    expect(c.cookieSecure, isFalse);
    expect(c.mailer, 'demo');
    expect(c.externalAuth, 'simulated');
    expect(c.cepProvider, 'viacep');
  });

  test('SESSION_TTL_SECONDS vale mais que SESSION_TTL_HOURS', () {
    final c = read({'DATABASE_PASSWORD': 'x', 'SESSION_TTL_HOURS': '2', 'SESSION_TTL_SECONDS': '120'});
    expect(c.sessionTtl, const Duration(seconds: 120));
    expect(read({'DATABASE_PASSWORD': 'x', 'SESSION_TTL_HOURS': '2'}).sessionTtl, const Duration(hours: 2));
  });

  test('escolhas fora da lista citam a variável', () {
    for (final env in [
      {'MAILER': 'pombo'},
      {'EXTERNAL_AUTH': 'x'},
      {'CEP_PROVIDER': 'correios'},
      {'REMEMBER_TTL_DAYS': '0'},
      {'COOKIE_SECURE': 'sim'},
    ]) {
      expect(() => read({'DATABASE_PASSWORD': 'x', ...env}),
          throwsA(isA<ConfigException>().having((e) => e.message, 'msg', contains(env.keys.first))));
    }
  });
}
