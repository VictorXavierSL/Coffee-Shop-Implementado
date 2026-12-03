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

  static const contractVersion = '1.2.0';
  static const serverVersion = '1.2.0';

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

    final password = values['DATABASE_PASSWORD'] ?? '';
    if (password.trim().isEmpty) {
      throw ConfigException('DATABASE_PASSWORD não foi definida. Copie server/.env.example para server/.env.');
    }

    // SESSION_TTL_SECONDS (onda 2) vale mais que SESSION_TTL_HOURS (onda 1), para encurtar a
    // sessão e ver a tela de senha (005 quickstart).
    final hours = number('SESSION_TTL_HOURS', 24, 1, 720);
    final seconds = number('SESSION_TTL_SECONDS', hours * 3600, 30, 720 * 3600);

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
