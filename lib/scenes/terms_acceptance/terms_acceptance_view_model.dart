import 'package:core/core.dart';
import 'package:design_system/design_system.dart';
import 'package:flutter/foundation.dart';

import '../../app/inter_screens/error_catalog.dart';
import '../../app/inter_screens/inter_screen_controller.dart';
import '../../app/inter_screens/inter_screen_texts.dart';
import '../../app/safe_change_notifier.dart';
import 'terms_acceptance_coordinator.dart';
import 'terms_acceptance_server.dart';

/// Aceite dos Termos e da Política (021-A US1 cenário 5 e US2): sem o aceite, a conta não usa o
/// app (o servidor também barra com `403 terms_acceptance_required`).
class TermsAcceptanceViewModel extends ChangeNotifier with SafeChangeNotifier, InterScreenController {
  TermsAcceptanceViewModel({required TermsAcceptanceServer server, required TermsAcceptanceCoordinator coordinator})
      : _server = server,
        _coordinator = coordinator;

  final TermsAcceptanceServer _server;
  final TermsAcceptanceCoordinator _coordinator;

  LegalVersions? _versions;
  String? _changesSummary;
  bool _checked = false;
  bool _isSaving = false;
  String? _message;

  LegalVersions? get versions => _versions;
  String? get changesSummary => _changesSummary;
  bool get checked => _checked;
  String? get message => _message;

  String get title => _changesSummary == null ? 'Antes de começar' : 'Atualizamos nossos termos';
  String get subtitle => _changesSummary == null
      ? 'Para usar o Coffee Shop, leia e aceite os Termos de Uso e a Política de Privacidade.'
      : 'Leia o que mudou e aceite a versão nova para continuar.';

  Future<void> load() => runBlocking(InterScreenTexts.readingTerms, _server.load, (r) {
        _versions = r.versions;
        _changesSummary = r.changesSummary;
        notifyListeners();
      });

  void toggle(bool? value) {
    _checked = value ?? !_checked;
    _message = null;
    notifyListeners();
  }

  void openTerms() => _coordinator.openDocument(LegalType.terms);
  void openPrivacy() => _coordinator.openDocument(LegalType.privacy);

  Future<void> accept() async {
    final v = _versions;
    if (v == null || !_checked || _isSaving) return;
    _isSaving = true;
    notifyListeners();
    final error = await runBlocking(InterScreenTexts.acceptingTerms, () => _server.accept(v),
        (User user) => afterRecovery(() => _coordinator.accepted(user)),
        isRead: false);
    _isSaving = false;
    if (error != null) {
      if (error.code == 'terms_outdated') {
        // Saiu outra versão enquanto a pessoa lia: mostra a nova e pede o aceite de novo.
        _versions = LegalVersions.fromDetails(error.details) ?? _versions;
        _checked = false;
        await load();
      }
      _message = ErrorCatalog.resolve(error).title;
    }
    notifyListeners();
  }

  /// Versão nova: "Agora não" (021-A US3); primeiro acesso: "Sair". Os dois encerram a sessão.
  String get logoutLabel => _changesSummary == null ? 'Sair' : 'Agora não';

  Future<void> logout() async {
    await _server.logout();
    _coordinator.loggedOut();
  }

  ActionButtonViewModel get acceptButton => ActionButtonFactory.primary(
        label: 'Aceitar e continuar',
        isLoading: _isSaving,
        isEnabled: (_checked && _versions != null) || _isSaving,
        onPressed: accept,
      );
}
