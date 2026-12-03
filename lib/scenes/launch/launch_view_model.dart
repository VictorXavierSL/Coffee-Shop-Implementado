import 'package:core/core.dart';
import 'package:flutter/foundation.dart';

import '../../app/inter_screens/inter_screen_controller.dart';
import '../../app/inter_screens/inter_screen_texts.dart';
import '../../app/safe_change_notifier.dart';
import 'launch_coordinator.dart';
import 'launch_server.dart';

/// "Tela invisível": não tem interação. Só decide para onde o app vai.
///
/// - Há sessão salva e o token é válido → Home.
/// - Não há sessão, ou o token expirou → Onboarding (e depois Login).
/// - Sem internet ou servidor fora do ar → inter tela da 004 (a sessão é **mantida**: não é
///   culpa do token). Loading: "Preparando seu café…".
class LaunchViewModel extends ChangeNotifier
    with SafeChangeNotifier, InterScreenController {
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

  Future<bool> _decide() async {
    final splash = Future<void>.delayed(minimumSplash);
    try {
      return await _resolveSession();
    } finally {
      await splash;
    }
  }

  void _go(bool goHome) => afterRecovery(
      goHome ? _coordinator.goToHome : _coordinator.goToOnboarding);

  /// Lança [ApiException] só quando não dá para falar com o servidor.
  Future<bool> _resolveSession() async {
    if (!_server.hasSession) return false;
    try {
      await _server.validateSession();
      return true;
    } on ApiException catch (e) {
      if (e.isServerDown || e.isNoInternet) rethrow;
      await _server.discardSession();
      return false;
    }
  }
}
