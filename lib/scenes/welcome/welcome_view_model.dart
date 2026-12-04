import 'package:core/core.dart';
import 'package:design_system/design_system.dart';
import 'package:flutter/widgets.dart';

import '../../app/inter_screens/error_catalog.dart';
import '../../app/inter_screens/inter_screen_controller.dart';
import '../../app/inter_screens/inter_screen_texts.dart';
import '../../app/safe_change_notifier.dart';
import 'welcome_coordinator.dart';
import 'welcome_server.dart';

/// Boas-vindas da conta lembrada (005 US5): foto ou iniciais, nome, "Entrar" e "Trocar de conta".
class WelcomeViewModel extends ChangeNotifier with SafeChangeNotifier, InterScreenController {
  WelcomeViewModel({
    required this.account,
    required WelcomeServer server,
    required WelcomeCoordinator coordinator,
    this.avatarImage,
  })  : _server = server,
        _coordinator = coordinator;

  final RememberedAccount account;
  final WelcomeServer _server;
  final WelcomeCoordinator _coordinator;
  final ImageProvider? avatarImage;

  String? _message;
  bool _isLoading = false;
  String? get message => _message;

  String get greeting => 'Que bom te ver, ${account.name.split(' ').first}!';

  bool get _usesProvider => account.provider != AuthProvider.password;

  Future<void> enter() async {
    if (_isLoading) return;
    if (!account.sessionActive) {
      await _sessionEnded(expired: false);
      return;
    }
    _isLoading = true;
    _message = null;
    notifyListeners();
    final error = await runBlocking(InterScreenTexts.welcomeBack, _server.resume,
        (User user) => afterRecovery(() => _coordinator.signedIn(user)),
        isRead: false);
    _isLoading = false;
    if (error != null) {
      if (error.code == 'session_expired') {
        notifyListeners();
        await _sessionEnded(expired: true);
        return;
      } else if (error.code == 'remembered_not_found' || error.code == 'staff_password_only') {
        // 024: conta que virou ADM ou entregador não entra pela boas-vindas; o aparelho já a esqueceu.
        _coordinator.goToLogin();
      } else {
        _message = ErrorCatalog.resolve(error).title;
      }
    }
    notifyListeners();
  }

  /// Sessão vencida: conta com senha → tela de senha; Google/Apple → repete a folha do provedor e
  /// entra, sem tela de senha (FR-017). Cancelar a folha deixa a pessoa na boas-vindas.
  Future<void> _sessionEnded({required bool expired}) async {
    if (!_usesProvider) {
      _coordinator.askPassword(account, expired: expired);
      return;
    }
    if (!await _coordinator.authorize(account.provider)) return;
    _isLoading = true;
    _message = null;
    notifyListeners();
    final error = await runBlocking(InterScreenTexts.welcomeBack, () => _server.external(account.provider),
        (User user) => afterRecovery(() => _coordinator.signedIn(user)),
        isRead: false);
    _isLoading = false;
    if (error != null) _message = ErrorCatalog.resolve(error).title;
    notifyListeners();
  }

  Future<void> switchAccount() async {
    await _server.forget();
    _coordinator.goToLogin();
  }

  AvatarViewModel get avatar => AvatarViewModel(
      initials: account.initials, image: avatarImage, size: AvatarSize.large, semanticLabel: 'Foto de ${account.name}');
  ActionButtonViewModel get enterButton => ActionButtonFactory.primary(label: 'Entrar', isLoading: _isLoading, onPressed: enter);

  /// Rodapé "projeto de estudo" (021-A T013): abre os documentos sem login.
  StudyFooterViewModel get footer => StudyFooterFactory.make(
        onTerms: () => _coordinator.openDocument(LegalType.terms),
        onPrivacy: () => _coordinator.openDocument(LegalType.privacy),
        onCredits: () => _coordinator.openDocument(LegalType.credits),
      );
}
