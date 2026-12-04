import 'package:core/core.dart';
import 'package:design_system/design_system.dart';
import 'package:flutter/foundation.dart';

import '../../app/inter_screens/error_catalog.dart';
import '../../app/inter_screens/inter_screen_controller.dart';
import '../../app/inter_screens/inter_screen_texts.dart';
import '../../app/safe_change_notifier.dart';
import 'login_coordinator.dart';
import 'login_server.dart';

/// Estado e ações da cena de login (005 US1, US3, US6).
///
/// E-mail **ou** usuário + senha, Google e Apple (simulados), "Esqueci minha senha", "Criar conta"
/// e o rodapé com Termos, Privacidade e Créditos (021-A). Loading "Entrando…"; senha errada,
/// bloqueio e validação ficam no formulário (catálogo da 004).
class LoginViewModel extends ChangeNotifier with SafeChangeNotifier, InterScreenController {
  LoginViewModel({required LoginServer server, required LoginCoordinator coordinator, String initialIdentifier = ''})
      : _server = server,
        _coordinator = coordinator,
        _identifier = initialIdentifier;

  final LoginServer _server;
  final LoginCoordinator _coordinator;

  String _identifier;
  String _password = '';
  String? _identifierError;
  String? _passwordError;
  String? _formError;
  bool _isLoading = false;
  AuthProvider? _providerLoading;

  String get identifier => _identifier;
  String get password => _password;
  String? get identifierError => _identifierError;
  String? get passwordError => _passwordError;
  String? get formError => _formError;
  bool get isLoading => _isLoading || _providerLoading != null;
  bool get canSubmit => _identifier.isNotEmpty && _password.isNotEmpty && !isLoading;

  final String demoHint = 'Conta de demonstração: ${MockDatabase.demoEmail} ou ${MockDatabase.demoUsername} · '
      'senha ${MockDatabase.demoPassword}. Google e Apple entram nas contas Bia e Caio. '
      'Painel de ADM: admin · senha 123456.';

  /// Aviso fixo do login (024 FR-002a).
  static const staffNotice = 'Contas ADM e de entregador entram só com senha.';

  // --------------------------------------------------------------- eventos

  void onIdentifierChanged(String value) {
    _identifier = value.trim();
    _identifierError = null;
    _formError = null;
    notifyListeners();
  }

  void onPasswordChanged(String value) {
    _password = value;
    _passwordError = null;
    _formError = null;
    notifyListeners();
  }

  Future<void> submit() async {
    if (isLoading) return;
    _identifierError = Validators.identifier(_identifier);
    _passwordError = Validators.password(_password);
    if (_identifierError != null || _passwordError != null) {
      notifyListeners();
      return;
    }
    _isLoading = true;
    _formError = null;
    notifyListeners();
    final identifier = _identifier;
    final password = _password;
    _lastAttempt = () => _server.login(identifier: identifier, password: password);
    final error = await runBlocking(
      InterScreenTexts.login,
      () => _server.login(identifier: _identifier, password: _password),
      (User user) => afterRecovery(() => _coordinator.signedIn(user)),
      isRead: false,
    );
    _isLoading = false;
    if (error != null) _formError = ErrorCatalog.resolve(error).title;
    notifyListeners();
  }

  Future<void> continueWith(AuthProvider provider) async {
    if (isLoading) return;
    if (!await _coordinator.authorize(provider)) return;
    _providerLoading = provider;
    _formError = null;
    _lastAttempt = () => _server.external(provider);
    notifyListeners();
    final error = await runBlocking(
      InterScreenTexts.login,
      () => _server.external(provider),
      (User user) => afterRecovery(() => _coordinator.signedIn(user)),
      isRead: false,
    );
    _providerLoading = null;
    if (error != null) _formError = ErrorCatalog.resolve(error).title;
    notifyListeners();
  }

  /// A última entrada tentada: o "Tentar de novo" da tela de perfil em análise a repete (030).
  Future<User> Function()? _lastAttempt;

  @override
  void onAccountRefused(ApiException error) {
    final hook = InterScreenEnvironment.accountRefused;
    if (hook == null) {
      _formError = ErrorCatalog.resolve(error).title;
      notifyListeners();
    } else {
      hook(error, retry: _lastAttempt);
    }
  }

  Future<void> forgotPassword() async {
    final message = await _coordinator.openRecovery(_identifier);
    if (message != null) _coordinator.showInfo(message);
  }

  void openRegister() => _coordinator.openRegister();
  void openTerms() => _coordinator.openDocument(LegalType.terms);
  void openPrivacy() => _coordinator.openDocument(LegalType.privacy);
  void openCredits() => _coordinator.openDocument(LegalType.credits);

  // ------------------------------------- ViewModels dos componentes do DS

  AppTextFieldViewModel get identifierField => AppTextFieldFactory.identifier(
        initialValue: _identifier,
        errorText: _identifierError,
        isEnabled: !isLoading,
        onChanged: onIdentifierChanged,
      );

  AppTextFieldViewModel get passwordField => AppTextFieldFactory.password(
        errorText: _passwordError,
        isEnabled: !isLoading,
        onChanged: onPasswordChanged,
        onSubmitted: (_) => submit(),
      );

  ActionButtonViewModel get submitButton => ActionButtonFactory.primary(
        label: 'Entrar',
        isLoading: _isLoading,
        isEnabled: canSubmit || _isLoading,
        onPressed: submit,
      );

  ProviderButtonViewModel get googleButton => ProviderButtonFactory.google(
      onPressed: isLoading ? null : () => continueWith(AuthProvider.google),
      isLoading: _providerLoading == AuthProvider.google);

  ProviderButtonViewModel get appleButton => ProviderButtonFactory.apple(
      onPressed: isLoading ? null : () => continueWith(AuthProvider.apple),
      isLoading: _providerLoading == AuthProvider.apple);

  StudyFooterViewModel get footer =>
      StudyFooterFactory.make(onTerms: openTerms, onPrivacy: openPrivacy, onCredits: openCredits);
}
