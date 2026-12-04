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

  test('pagamento (007): padrões, faixa da espera e valores inválidos citam a variável', () {
    final c = read({'DATABASE_PASSWORD': 'x'});
    expect(c.paymentApprovalRate, 0.8);
    expect(c.paymentSimulation, 'scenarios');
    expect((c.paymentDelayMin, c.paymentDelayMax), (const Duration(seconds: 1), const Duration(seconds: 3)));
    expect(c.paymentTimeout, const Duration(seconds: 15));
    final zero = read({'DATABASE_PASSWORD': 'x', 'PAYMENT_DELAY_MS': '0'});
    expect((zero.paymentDelayMin, zero.paymentDelayMax), (Duration.zero, Duration.zero));
    for (final env in [
      {'PAYMENT_APPROVAL_RATE': '1.5'},
      {'PAYMENT_SIMULATION': 'sempre'},
      {'PAYMENT_DELAY_MS': '3000-1000'},
      {'PAYMENT_TIMEOUT_MS': '10'},
    ]) {
      expect(() => read({'DATABASE_PASSWORD': 'x', ...env}),
          throwsA(isA<ConfigException>().having((e) => e.message, 'msg', contains(env.keys.first))));
    }
  });

  test('variáveis do Pix (015): padrões, número só e faixas inválidas', () {
    final c = read({'DATABASE_PASSWORD': 'x'});
    expect(c.pixExpiry, const Duration(minutes: 10));
    expect((c.pixSettleMin, c.pixSettleMax), (const Duration(seconds: 5), const Duration(seconds: 15)));
    final fixed = read({'DATABASE_PASSWORD': 'x', 'PIX_SETTLE_SECONDS': '8', 'PIX_EXPIRY_SECONDS': '30'});
    expect((fixed.pixSettleMin, fixed.pixSettleMax), (const Duration(seconds: 8), const Duration(seconds: 8)));
    expect(fixed.pixExpiry, const Duration(seconds: 30));
    for (final env in [
      {'PIX_EXPIRY_SECONDS': '0'},
      {'PIX_EXPIRY_SECONDS': '7200'},
      {'PIX_SETTLE_SECONDS': '15-5'},
      {'PIX_SETTLE_SECONDS': 'logo'},
    ]) {
      expect(() => read({'DATABASE_PASSWORD': 'x', ...env}),
          throwsA(isA<ConfigException>().having((e) => e.message, 'msg', contains(env.keys.first))));
    }
  });

  test('variáveis da onda 5 (008, 016, 018): padrões e valores inválidos', () {
    final c = read({'DATABASE_PASSWORD': 'x'});
    expect(c.mapProvider, 'osm');
    expect(c.mapTileUrl, contains('{z}'));
    expect(c.mapTimeout, const Duration(seconds: 5));
    expect(c.deliveryConfirmTimeout, const Duration(minutes: 60));
    expect(c.fiscalIssuer, 'simulated');
    final demo = read({'DATABASE_PASSWORD': 'x', 'MAP_PROVIDER': 'simulated', 'MAP_TILE_URL': '',
        'DELIVERY_CONFIRM_TIMEOUT_MIN': '2'});
    expect((demo.mapProvider, demo.mapTileUrl), ('simulated', ''));
    expect(demo.deliveryConfirmTimeout, const Duration(minutes: 2));
    for (final env in [
      {'MAP_PROVIDER': 'google'},
      {'MAP_TIMEOUT_MS': '10'},
      {'DELIVERY_CONFIRM_TIMEOUT_MIN': '0'},
      {'FISCAL_ISSUER': 'sefaz'},
    ]) {
      expect(() => read({'DATABASE_PASSWORD': 'x', ...env}),
          throwsA(isA<ConfigException>().having((e) => e.message, 'msg', contains(env.keys.first))));
    }
  });
}
