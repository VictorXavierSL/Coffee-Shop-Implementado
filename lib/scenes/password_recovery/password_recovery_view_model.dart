import 'dart:async';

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
/// "Caixa de demonstração" (simulada), cujo aviso só aparece com a rota ligada (FR-023). Um novo
/// código só pode ser pedido 60 s depois do anterior (FR-021).
class PasswordRecoveryViewModel extends ChangeNotifier with SafeChangeNotifier, InterScreenController {
  PasswordRecoveryViewModel({
    required PasswordRecoveryServer server,
    required PasswordRecoveryCoordinator coordinator,
    String identifier = '',
    DateTime Function()? clock,
  })  : _server = server,
        _coordinator = coordinator,
        _identifier = identifier,
        _clock = clock ?? DateTime.now;

  /// Intervalo mínimo entre dois pedidos de código (FR-021; o servidor confere igual).
  static const resendInterval = Duration(seconds: 60);

  final PasswordRecoveryServer _server;
  final PasswordRecoveryCoordinator _coordinator;
  final DateTime Function() _clock;
  DateTime? _requestedAt;
  Timer? _ticker;
  bool _inboxAvailable = false;

  /// O aviso "Caixa de demonstração" aparece? Só com a rota de demonstração ligada.
  bool get inboxAvailable => _inboxAvailable;

  /// Segundos até poder pedir outro código (0 = pode pedir).
  int get resendSeconds {
    final at = _requestedAt;
    if (at == null) return 0;
    final left = resendInterval - _clock().difference(at);
    return left.isNegative ? 0 : (left.inMilliseconds / 1000).ceil();
  }

  bool get canAskAgain => resendSeconds == 0;

  String get askAgainLabel => canAskAgain ? 'Pedir outro código' : 'Pedir outro código em ${resendSeconds}s';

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
      _startResendCountdown();
    }, isRead: false);
    _isLoading = false;
    if (error != null) _identifierError = ErrorCatalog.resolve(error).title;
    notifyListeners();
    if (error == null) {
      _inboxAvailable = await _server.demoInboxAvailable(_identifier);
      notifyListeners();
    }
  }

  void _startResendCountdown() {
    _requestedAt = _clock();
    _ticker?.cancel();
    _ticker = Timer.periodic(const Duration(seconds: 1), (t) {
      if (canAskAgain) t.cancel();
      notifyListeners();
    });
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

  /// "Pedir outro código": volta ao primeiro passo com o identificador preenchido. Antes dos
  /// 60 s não faz nada (o botão fica desativado com a contagem).
  void askAgain() {
    if (!canAskAgain) return;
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

  @override
  void dispose() {
    _ticker?.cancel();
    super.dispose();
  }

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
