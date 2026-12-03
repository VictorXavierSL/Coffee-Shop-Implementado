import 'address/cep_provider.dart';
import 'auth/external_identity.dart';
import 'auth/password_hasher.dart';
import 'auth/session_service.dart';
import 'config.dart';
import 'db/database.dart';

/// Dependências compartilhadas pelas rotas do servidor.
class AppContext {
  AppContext({
    required this.config,
    required this.db,
    required this.hasher,
    required this.sessions,
    required this.now,
    required this.log,
    ExternalIdentityProvider? externalProvider,
    CepProvider? cepProvider,
  })  : externalProvider = externalProvider ??
            (config.externalAuth == 'real' ? const RealProviderPlaceholder() : const SimulatedProvider()),
        cepProvider = cepProvider ?? (config.cepProvider == 'simulated' ? SimulatedCepProvider() : ViaCepProvider());

  final Config config;
  final Database db;
  final PasswordHasher hasher;
  final SessionService sessions;

  /// Relógio injetável: as regras de tempo (sessão, bloqueio, idempotência) usam este, não o
  /// `now()` do banco, para os testes avançarem o tempo.
  final DateTime Function() now;

  /// Log do servidor (terminal). Nunca recebe senha, token, lembrete nem código.
  final void Function(String line) log;

  /// Google/Apple (`EXTERNAL_AUTH`, 005 R6).
  final ExternalIdentityProvider externalProvider;

  /// Serviço de CEP (`CEP_PROVIDER`, 014-A R1).
  final CepProvider cepProvider;
}
