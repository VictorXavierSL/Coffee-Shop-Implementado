import 'package:core/core.dart';
import 'package:flutter/foundation.dart';

import '../../app/inter_screens/inter_screen_controller.dart';
import '../../app/inter_screens/inter_screen_texts.dart';
import '../../app/safe_change_notifier.dart';
import 'launch_coordinator.dart';
import 'launch_server.dart';

/// Para onde a abertura leva.
sealed class LaunchDestination {
  const LaunchDestination();
}

class GoSignedIn extends LaunchDestination {
  const GoSignedIn(this.user);
  final User user;
}

class GoWelcome extends LaunchDestination {
  const GoWelcome(this.account);
  final RememberedAccount account;
}

class GoOnboarding extends LaunchDestination {
  const GoOnboarding();
}

/// Conta lembrada que virou ADM ou entregador (024 FR-002a): o aparelho a esquece e abre o login
/// completo.
class GoLogin extends LaunchDestination {
  const GoLogin();
}

/// Perfil em análise ou bloqueado (030): a tela da situação, com a conta já esquecida.
class GoAccountState extends LaunchDestination {
  const GoAccountState(this.error);
  final ApiException error;
}

/// "Tela invisível": não tem interação. Só decide para onde o app vai.
///
/// - Há sessão salva e o token é válido → fila pós-login (termos, endereço, Home).
/// - Sem sessão (ou token vencido) e com conta lembrada → boas-vindas (005 US5).
/// - Senão → Onboarding (e depois Login).
/// - Sem internet ou servidor fora do ar → inter tela da 004 (a sessão é **mantida**: não é
///   culpa do token). Loading: "Preparando seu café…".
class LaunchViewModel extends ChangeNotifier with SafeChangeNotifier, InterScreenController {
  LaunchViewModel({
    required LaunchServer server,
    required LaunchCoordinator coordinator,
    this.minimumSplash = const Duration(milliseconds: 700),
  })  : _server = server,
        _coordinator = coordinator;

  final LaunchServer _server;
  final LaunchCoordinator _coordinator;
  final Duration minimumSplash;

  bool _started = false;

  Future<void> start() async {
    if (_started) return;
    _started = true;
    await runBlocking(InterScreenTexts.launch, _decide, _go);
  }

  Future<LaunchDestination> _decide() async {
    final splash = Future<void>.delayed(minimumSplash);
    try {
      return await _resolve();
    } finally {
      await splash;
    }
  }

  void _go(LaunchDestination d) => afterRecovery(() => switch (d) {
        GoSignedIn(:final user) => _coordinator.signedIn(user),
        GoWelcome(:final account) => _coordinator.goToWelcome(account),
        GoOnboarding() => _coordinator.goToOnboarding(),
        GoLogin() => _coordinator.goToLogin(),
        GoAccountState(:final error) => _coordinator.goToAccountState(error),
      });

  static const _accountCodes = {'account_under_review', 'account_suspended'}; // 030

  /// Lança [ApiException] só quando não dá para falar com o servidor.
  Future<LaunchDestination> _resolve() async {
    if (_server.hasSession) {
      try {
        return GoSignedIn(await _server.validateSession());
      } on ApiException catch (e) {
        if (e.isServerDown || e.isNoInternet) rethrow;
        if (_accountCodes.contains(e.code)) return GoAccountState(e);
        _server.discardSession();
      }
    }
    try {
      final account = await _server.remembered();
      return account == null ? const GoOnboarding() : GoWelcome(account);
    } on ApiException catch (e) {
      if (e.isServerDown || e.isNoInternet) rethrow;
      if (e.code == 'staff_password_only') return const GoLogin();
      if (_accountCodes.contains(e.code)) return GoAccountState(e);
      return const GoOnboarding();
    }
  }
}
