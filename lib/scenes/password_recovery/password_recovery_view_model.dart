import 'package:core/core.dart';
import 'package:design_system/design_system.dart';
import 'package:flutter/foundation.dart';

import '../../app/inter_screens/error_catalog.dart';
import '../../app/inter_screens/inter_screen_controller.dart';
import '../../app/inter_screens/inter_screen_texts.dart';
import '../../app/safe_change_notifier.dart';
import 'password_recovery_coordinator.dart';
import 'password_recovery_server.dart';

enum RecoveryStep { identify, reset }

/// Recuperação de senha com código de 6 dígitos (005 US6). Na demonstração o código chega na
/// "📬 Caixa de demonstração" (simulada).
class PasswordRecoveryViewModel extends ChangeNotifier with SafeChangeNotifier, InterScreenController {
  PasswordRecoveryViewModel({
    required PasswordRecoveryServer server,
    required PasswordRecoveryCoordinator coordinator,
    String identifier = '',
  })  : _server = server,
        _coordinator = coordinator,
        _identifier = identifier;

  final PasswordRecoveryServer _server;
  final PasswordRecoveryCoordinator _coordinator;

  RecoveryStep _step = RecoveryStep.identify;
  String _identifier;
  String _code = '';
  String _newPassword = '';
  String? _identifierError;
  String? _codeError;
  String? _passwordError;
  String? _notice;
  bool _isLoading = false;

  RecoveryStep get step => _step;
  String get identifier => _identifier;
  String? get notice => _notice;
  String? get codeError => _codeError;

  void onIdentifier(String v) {
    _identifier = v.trim();
    _identifierError = null;
    notifyListeners();
  }

  void onCode(String v) {
    _code = v;
    _codeError = null;
    notifyListeners();
  }

  void onNewPassword(String v) {
    _newPassword = v;
    _passwordError = null;
    notifyListeners();
  }

  Future<void> requestCode() async {
    _identifierError = Validators.identifier(_identifier);
    if (_identifierError != null || _isLoading) {
      notifyListeners();
      return;
    }
    _isLoading = true;
    notifyListeners();
    final error = await runBlocking(InterScreenTexts.sendingCode, () => _server.requestCode(_identifier), (_) {
      _step = RecoveryStep.reset;
      _notice = InterScreenTexts.codeSent;
    }, isRead: false);
    _isLoading = false;
    if (error != null) _identifierError = ErrorCatalog.resolve(error).title;
    notifyListeners();
  }

  Future<void> reset() async {
    if (_isLoading) return;
    _codeError = RegExp(r'^\d{6}$').hasMatch(_code) ? null : 'Digite os 6 números do código.';
    _passwordError = Validators.newPassword(_newPassword);
    if (_codeError != null || _passwordError != null) {
      notifyListeners();
      return;
    }
    _isLoading = true;
    notifyListeners();
    final error = await runBlocking(
      InterScreenTexts.changingPassword,
      () => _server.reset(identifier: _identifier, code: _code, newPassword: _newPassword),
      (_) => afterRecovery(() => _coordinator.done(InterScreenTexts.passwordChanged)),
      isRead: false,
    );
    _isLoading = false;
    if (error != null) {
      if (error.code == 'validation_error') {
        _passwordError = InterScreenTexts.validation;
      } else {
        _codeError = ErrorCatalog.resolve(error).title;
      }
    }
    notifyListeners();
  }

  /// "Pedir outro código": volta ao primeiro passo com o identificador preenchido.
  void askAgain() {
    _step = RecoveryStep.identify;
    _code = '';
    _codeError = null;
    _notice = null;
    notifyListeners();
  }

  Future<void> openDemoInbox() async {
    try {
      await _coordinator.showDemoMessage(await _server.latestDemoMessage(_identifier));
    } on ApiException catch (e) {
      _notice = ErrorCatalog.resolve(e).title;
      notifyListeners();
    }
  }

  void back() => _coordinator.back();

  AppTextFieldViewModel get identifierField => AppTextFieldFactory.identifier(
      initialValue: _identifier, errorText: _identifierError, isEnabled: !_isLoading, onChanged: onIdentifier);
  CodeInputViewModel get codeInput => CodeInputFactory.sixDigits(onChanged: onCode, errorText: _codeError, autofocus: true);
  AppTextFieldViewModel get passwordField => AppTextFieldFactory.password(
      label: 'Senha nova', hint: 'Crie uma senha', errorText: _passwordError, isEnabled: !_isLoading, onChanged: onNewPassword,
      onSubmitted: (_) => reset());
  PasswordRulesViewModel get passwordRules => PasswordRulesFactory.forPassword(_newPassword);
  ActionButtonViewModel get requestButton =>
      ActionButtonFactory.primary(label: 'Enviar código', isLoading: _isLoading, onPressed: requestCode);
  ActionButtonViewModel get resetButton =>
      ActionButtonFactory.primary(label: 'Trocar senha', isLoading: _isLoading, onPressed: reset);
}
