import 'package:core/core.dart';
import 'package:design_system/design_system.dart';
import 'package:flutter/foundation.dart';

import '../../app/inter_screens/error_catalog.dart';
import '../../app/inter_screens/inter_screen_controller.dart';
import '../../app/inter_screens/inter_screen_texts.dart';
import '../../app/safe_change_notifier.dart';
import 'login_coordinator.dart';
import 'login_server.dart';

/// Estado e ações da cena de login.
///
/// Tudo o que acontece na View chega aqui. A ViewModel valida, chama o
/// Server (troca de dados) e pede ao Coordinator a próxima tela. Loading "Entrando…" e os
/// erros pelo catálogo da 004: senha errada, bloqueio e validação ficam no formulário.
class LoginViewModel extends ChangeNotifier
    with SafeChangeNotifier, InterScreenController {
  LoginViewModel(
      {required LoginServer server, required LoginCoordinator coordinator})
      : _server = server,
        _coordinator = coordinator;

  final LoginServer _server;
  final LoginCoordinator _coordinator;

  String _email = '';
  String _password = '';
  String? _emailError;
  String? _passwordError;
  String? _formError;
  bool _isLoading = false;

  String get email => _email;
  String get password => _password;
  String? get emailError => _emailError;
  String? get passwordError => _passwordError;
  String? get formError => _formError;
  bool get isLoading => _isLoading;
  bool get canSubmit =>
      _email.isNotEmpty && _password.isNotEmpty && !_isLoading;

  final String demoHint =
      'Conta de demonstração: ${MockDatabase.demoEmail} · senha ${MockDatabase.demoPassword}';

  // --------------------------------------------------------------- eventos

  void onEmailChanged(String value) {
    _email = value.trim();
    _emailError = null;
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
    if (_isLoading) return;
    _emailError = Validators.email(_email);
    _passwordError = Validators.password(_password);
    if (_emailError != null || _passwordError != null) {
      notifyListeners();
      return;
    }

    _isLoading = true;
    _formError = null;
    notifyListeners();
    final error = await runBlocking(
      InterScreenTexts.login,
      () => _server.login(email: _email, password: _password),
      (_) => afterRecovery(_coordinator.goToHome),
      isRead: false,
    );
    _isLoading = false;
    if (error != null) {
      // Senha errada, conta bloqueada (com os minutos) ou validação: no formulário.
      _formError = ErrorCatalog.resolve(error).title;
    }
    notifyListeners();
  }

  // ------------------------------------- ViewModels dos componentes do DS

  AppTextFieldViewModel get emailField => AppTextFieldFactory.email(
        errorText: _emailError,
        isEnabled: !_isLoading,
        onChanged: onEmailChanged,
      );

  AppTextFieldViewModel get passwordField => AppTextFieldFactory.password(
        errorText: _passwordError,
        isEnabled: !_isLoading,
        onChanged: onPasswordChanged,
        onSubmitted: (_) => submit(),
      );

  ActionButtonViewModel get submitButton => ActionButtonFactory.primary(
        label: 'Entrar',
        isLoading: _isLoading,
        isEnabled: canSubmit || _isLoading,
        onPressed: submit,
      );
}
