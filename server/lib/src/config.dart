import 'dart:io';

/// Configuração do servidor, lida das variáveis de ambiente e de `server/.env`
/// (as do sistema têm prioridade). Ver `specs/002-servidor-mock-postgres/contracts/cli-e-configuracao.md`
/// e, para as variáveis da onda 2, os planos da 005 e da 014-A.
class Config {
  Config({
    this.port = 8080,
    this.databaseHost = 'localhost',
    this.databasePort = 5432,
    this.databaseName = 'coffee_shop',
    this.databaseUser = 'coffee',
    this.databasePassword = '',
    this.sessionTtl = const Duration(hours: 24),
    this.demoMode = true,
    this.demoResetKey = '',
    this.bcryptCost = 10,
    this.debugDelay = Duration.zero,
    this.rememberTtl = const Duration(days: 30),
    this.cookieSecure = false,
    this.mailer = 'demo',
    this.externalAuth = 'simulated',
    this.cepProvider = 'viacep',
    this.recommendationChance = 0.25,
    this.paymentApprovalRate = 0.8,
    this.paymentSimulation = 'scenarios',
    this.paymentDelayMin = const Duration(milliseconds: 1000),
    this.paymentDelayMax = const Duration(milliseconds: 3000),
    this.paymentTimeout = const Duration(milliseconds: 15000),
    this.pixExpiry = const Duration(seconds: 600),
    this.pixSettleMin = const Duration(seconds: 5),
    this.pixSettleMax = const Duration(seconds: 15),
    this.mapProvider = 'osm',
    this.mapRouteUrl = 'https://router.project-osrm.org',
    this.mapGeocodeUrl = 'https://nominatim.openstreetmap.org',
    this.mapTileUrl = 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
    this.mapContact = '',
    this.mapTimeout = const Duration(milliseconds: 5000),
    this.mapCacheDays = 30,
    this.deliveryConfirmTimeout = const Duration(minutes: 60),
    this.deliverySweepInterval = const Duration(seconds: 30),
    this.fiscalIssuer = 'simulated',
    this.fiscalRetryInterval = const Duration(seconds: 30),
  });

  final int port;
  final String databaseHost;
  final int databasePort;
  final String databaseName;
  final String databaseUser;
  final String databasePassword;
  final Duration sessionTtl;
  final bool demoMode;
  final String demoResetKey;
  final int bcryptCost;

  /// Atraso artificial em toda resposta (só vale com [demoMode]).
  final Duration debugDelay;

  /// Validade do lembrete do aparelho (`REMEMBER_TTL_DAYS`, 005 research R1).
  final Duration rememberTtl;

  /// Cookie `cs_remember` com `Secure` (`COOKIE_SECURE`, quando servido por https).
  final bool cookieSecure;

  /// Carteiro da recuperação de senha: `demo` (caixa de demonstração) ou `smtp` (005 R7).
  final String mailer;

  /// Google/Apple: `simulated` ou `real` (005 R6).
  final String externalAuth;

  /// Serviço de CEP: `viacep` ou `simulated` (014-A R1).
  final String cepProvider;

  /// Chance (0 a 1) de o app mostrar o popup da indicação do dia (`RECOMMENDATION_CHANCE`, 006 R7).
  final double recommendationChance;

  /// Chance de aprovar os produtos comuns (`PAYMENT_APPROVAL_RATE`, 007 research R4).
  final double paymentApprovalRate;

  /// `scenarios` usa as marcas dos produtos; `random` as ignora (`PAYMENT_SIMULATION`, 007 FR-009).
  final String paymentSimulation;

  /// Espera simulada do banco (`PAYMENT_DELAY_MS`: `1000-3000` ou um número só).
  final Duration paymentDelayMin;
  final Duration paymentDelayMax;

  /// Tempo limite do banco (`PAYMENT_TIMEOUT_MS`); estourou → estorno (007 research R5).
  final Duration paymentTimeout;

  /// Prazo do Pix (`PIX_EXPIRY_SECONDS`, 015 FR-007).
  final Duration pixExpiry;

  /// Quando o banco simulado responde ao Pix (`PIX_SETTLE_SECONDS`: `5-15` ou um número só).
  final Duration pixSettleMin;
  final Duration pixSettleMax;

  /// Mapa (008): `osm` (OSRM + Nominatim) ou `simulated` (plano B sempre).
  final String mapProvider;
  final String mapRouteUrl;
  final String mapGeocodeUrl;

  /// Modelo das imagens do mapa (`{z}/{x}/{y}`); vazio = o app usa só o mapa simplificado.
  final String mapTileUrl;

  /// Contato no `User-Agent` dos serviços públicos (política do Nominatim). Vazio = sem contato.
  final String mapContact;
  final Duration mapTimeout;
  final int mapCacheDays;

  /// Prazos da confirmação da entrega (016 FR-024, `DELIVERY_CONFIRM_TIMEOUT_MIN`).
  final Duration deliveryConfirmTimeout;
  final Duration deliverySweepInterval;

  /// Emissor da nota (018 FR-009): só `simulated` nesta versão.
  final String fiscalIssuer;
  final Duration fiscalRetryInterval;

  static const contractVersion = '1.6.0';
  static const serverVersion = '1.6.0';

  /// Lê o ambiente. [envFile] padrão: `.env` na pasta atual (rode dentro de `server/`).
  /// Valor inválido → [ConfigException] citando a variável, sem mostrar segredos.
  factory Config.fromEnvironment({String envFile = '.env', Map<String, String>? environment}) {
    final values = <String, String>{
      ...readEnvFile(envFile),
      ...(environment ?? Platform.environment),
    };
    String text(String name, String fallback) {
      final v = values[name];
      return v == null || v.trim().isEmpty ? fallback : v.trim();
    }

    int number(String name, int fallback, int min, int max) {
      final raw = values[name];
      if (raw == null || raw.trim().isEmpty) return fallback;
      final v = int.tryParse(raw.trim());
      if (v == null || v < min || v > max) {
        throw ConfigException('$name deve ser um número inteiro de $min a $max (veio "${raw.trim()}").');
      }
      return v;
    }

    bool flag(String name, bool fallback) {
      final raw = values[name]?.trim().toLowerCase();
      if (raw == null || raw.isEmpty) return fallback;
      if (raw == 'true' || raw == '1') return true;
      if (raw == 'false' || raw == '0') return false;
      throw ConfigException('$name deve ser true ou false (veio "$raw").');
    }

    String choice(String name, String fallback, Set<String> allowed) {
      final v = text(name, fallback).toLowerCase();
      if (!allowed.contains(v)) {
        throw ConfigException('$name deve ser ${allowed.join(' ou ')} (veio "$v").');
      }
      return v;
    }

    double chance(String name, double fallback) {
      final raw = values[name];
      if (raw == null || raw.trim().isEmpty) return fallback;
      final v = double.tryParse(raw.trim());
      if (v == null || v < 0 || v > 1) {
        throw ConfigException('$name deve ser um número de 0 a 1 (veio "${raw.trim()}").');
      }
      return v;
    }

    /// `1000-3000` ou `0`: espera de [min] a [max] ms (cada ponta de 0 a 10 000).
    (Duration, Duration) delayRange(String name, int min, int max) {
      final raw = values[name]?.trim();
      if (raw == null || raw.isEmpty) return (Duration(milliseconds: min), Duration(milliseconds: max));
      final parts = raw.split('-').map((p) => int.tryParse(p.trim())).toList();
      final ok = parts.length <= 2 &&
          parts.every((p) => p != null && p >= 0 && p <= 10000) &&
          (parts.length == 1 || parts[0]! <= parts[1]!);
      if (!ok) {
        throw ConfigException('$name deve ser um número de 0 a 10000 ou uma faixa como 1000-3000 (veio "$raw").');
      }
      return (Duration(milliseconds: parts.first!), Duration(milliseconds: parts.last!));
    }

    /// `5-15` ou `10`: de [min] a [max] segundos (cada ponta de 0 a 600).
    (Duration, Duration) secondsRange(String name, int min, int max) {
      final raw = values[name]?.trim();
      if (raw == null || raw.isEmpty) return (Duration(seconds: min), Duration(seconds: max));
      final parts = raw.split('-').map((p) => int.tryParse(p.trim())).toList();
      final ok = parts.length <= 2 &&
          parts.every((p) => p != null && p >= 0 && p <= 600) &&
          (parts.length == 1 || parts[0]! <= parts[1]!);
      if (!ok) {
        throw ConfigException('$name deve ser um número de 0 a 600 ou uma faixa como 5-15 (veio "$raw").');
      }
      return (Duration(seconds: parts.first!), Duration(seconds: parts.last!));
    }

    final password = values['DATABASE_PASSWORD'] ?? '';
    if (password.trim().isEmpty) {
      throw ConfigException('DATABASE_PASSWORD não foi definida. Copie server/.env.example para server/.env.');
    }

    // SESSION_TTL_SECONDS (onda 2) vale mais que SESSION_TTL_HOURS (onda 1), para encurtar a
    // sessão e ver a tela de senha (005 quickstart).
    final hours = number('SESSION_TTL_HOURS', 24, 1, 720);
    final seconds = number('SESSION_TTL_SECONDS', hours * 3600, 30, 720 * 3600);
    final paymentDelay = delayRange('PAYMENT_DELAY_MS', 1000, 3000);
    final pixSettle = secondsRange('PIX_SETTLE_SECONDS', 5, 15);

    return Config(
      port: number('PORT', 8080, 1, 65535),
      databaseHost: text('DATABASE_HOST', 'localhost'),
      databasePort: number('DATABASE_PORT', 5432, 1, 65535),
      databaseName: text('DATABASE_NAME', 'coffee_shop'),
      databaseUser: text('DATABASE_USER', 'coffee'),
      databasePassword: password.trim(),
      sessionTtl: Duration(seconds: seconds),
      demoMode: flag('DEMO_MODE', true),
      demoResetKey: (values['DEMO_RESET_KEY'] ?? '').trim(),
      bcryptCost: number('BCRYPT_COST', 10, 4, 14),
      debugDelay: Duration(milliseconds: number('SERVER_DEBUG_DELAY_MS', 0, 0, 5000)),
      rememberTtl: Duration(days: number('REMEMBER_TTL_DAYS', 30, 1, 365)),
      cookieSecure: flag('COOKIE_SECURE', false),
      mailer: choice('MAILER', 'demo', {'demo', 'smtp'}),
      externalAuth: choice('EXTERNAL_AUTH', 'simulated', {'simulated', 'real'}),
      cepProvider: choice('CEP_PROVIDER', 'viacep', {'viacep', 'simulated'}),
      recommendationChance: chance('RECOMMENDATION_CHANCE', 0.25),
      paymentApprovalRate: chance('PAYMENT_APPROVAL_RATE', 0.8),
      paymentSimulation: choice('PAYMENT_SIMULATION', 'scenarios', {'scenarios', 'random'}),
      paymentDelayMin: paymentDelay.$1,
      paymentDelayMax: paymentDelay.$2,
      paymentTimeout: Duration(milliseconds: number('PAYMENT_TIMEOUT_MS', 15000, 1000, 60000)),
      pixExpiry: Duration(seconds: number('PIX_EXPIRY_SECONDS', 600, 1, 3600)),
      pixSettleMin: pixSettle.$1,
      pixSettleMax: pixSettle.$2,
      mapProvider: choice('MAP_PROVIDER', 'osm', {'osm', 'simulated'}),
      mapRouteUrl: text('MAP_ROUTE_URL', 'https://router.project-osrm.org'),
      mapGeocodeUrl: text('MAP_GEOCODE_URL', 'https://nominatim.openstreetmap.org'),
      mapTileUrl: values.containsKey('MAP_TILE_URL')
          ? values['MAP_TILE_URL']!.trim()
          : 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
      mapContact: (values['MAP_CONTACT'] ?? '').trim(),
      mapTimeout: Duration(milliseconds: number('MAP_TIMEOUT_MS', 5000, 500, 30000)),
      mapCacheDays: number('MAP_CACHE_DAYS', 30, 1, 365),
      deliveryConfirmTimeout: Duration(minutes: number('DELIVERY_CONFIRM_TIMEOUT_MIN', 60, 1, 1440)),
      deliverySweepInterval: Duration(seconds: number('DELIVERY_SWEEP_SECONDS', 30, 1, 3600)),
      fiscalIssuer: choice('FISCAL_ISSUER', 'simulated', {'simulated'}),
      fiscalRetryInterval: Duration(seconds: number('FISCAL_RETRY_SECONDS', 30, 1, 3600)),
    );
  }

  Config copyWith({
    String? databaseName,
    bool? demoMode,
    String? demoResetKey,
    int? bcryptCost,
    Duration? sessionTtl,
    Duration? rememberTtl,
    bool? cookieSecure,
    String? mailer,
    String? externalAuth,
    String? cepProvider,
    double? recommendationChance,
    double? paymentApprovalRate,
    String? paymentSimulation,
    Duration? paymentDelayMin,
    Duration? paymentDelayMax,
    Duration? paymentTimeout,
    Duration? pixExpiry,
    Duration? pixSettleMin,
    Duration? pixSettleMax,
    String? mapProvider,
    String? mapTileUrl,
    Duration? deliveryConfirmTimeout,
  }) =>
      Config(
        port: port,
        databaseHost: databaseHost,
        databasePort: databasePort,
        databaseName: databaseName ?? this.databaseName,
        databaseUser: databaseUser,
        databasePassword: databasePassword,
        sessionTtl: sessionTtl ?? this.sessionTtl,
        demoMode: demoMode ?? this.demoMode,
        demoResetKey: demoResetKey ?? this.demoResetKey,
        bcryptCost: bcryptCost ?? this.bcryptCost,
        debugDelay: debugDelay,
        rememberTtl: rememberTtl ?? this.rememberTtl,
        cookieSecure: cookieSecure ?? this.cookieSecure,
        mailer: mailer ?? this.mailer,
        externalAuth: externalAuth ?? this.externalAuth,
        cepProvider: cepProvider ?? this.cepProvider,
        recommendationChance: recommendationChance ?? this.recommendationChance,
        paymentApprovalRate: paymentApprovalRate ?? this.paymentApprovalRate,
        paymentSimulation: paymentSimulation ?? this.paymentSimulation,
        paymentDelayMin: paymentDelayMin ?? this.paymentDelayMin,
        paymentDelayMax: paymentDelayMax ?? this.paymentDelayMax,
        paymentTimeout: paymentTimeout ?? this.paymentTimeout,
        pixExpiry: pixExpiry ?? this.pixExpiry,
        pixSettleMin: pixSettleMin ?? this.pixSettleMin,
        pixSettleMax: pixSettleMax ?? this.pixSettleMax,
        mapProvider: mapProvider ?? this.mapProvider,
        mapRouteUrl: mapRouteUrl,
        mapGeocodeUrl: mapGeocodeUrl,
        mapTileUrl: mapTileUrl ?? this.mapTileUrl,
        mapContact: mapContact,
        mapTimeout: mapTimeout,
        mapCacheDays: mapCacheDays,
        deliveryConfirmTimeout: deliveryConfirmTimeout ?? this.deliveryConfirmTimeout,
        deliverySweepInterval: deliverySweepInterval,
        fiscalIssuer: fiscalIssuer,
        fiscalRetryInterval: fiscalRetryInterval,
      );

  /// Carregador simples de `.env` (sem pacote): `CHAVE=valor`, linhas `#` ignoradas.
  static Map<String, String> readEnvFile(String path) {
    final file = File(path);
    if (!file.existsSync()) return const {};
    final out = <String, String>{};
    for (final line in file.readAsLinesSync()) {
      final t = line.trim();
      if (t.isEmpty || t.startsWith('#')) continue;
      final i = t.indexOf('=');
      if (i <= 0) continue;
      var value = t.substring(i + 1).trim();
      if (value.length >= 2 && value.startsWith('"') && value.endsWith('"')) {
        value = value.substring(1, value.length - 1);
      }
      out[t.substring(0, i).trim()] = value;
    }
    return out;
  }
}

class ConfigException implements Exception {
  ConfigException(this.message);
  final String message;

  @override
  String toString() => 'Configuração inválida: $message';
}
