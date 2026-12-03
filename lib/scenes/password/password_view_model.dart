import 'package:core/core.dart';
import 'package:design_system/design_system.dart';
import 'package:flutter/widgets.dart';

import '../../app/inter_screens/error_catalog.dart';
import '../../app/inter_screens/inter_screen_controller.dart';
import '../../app/inter_screens/inter_screen_texts.dart';
import '../../app/safe_change_notifier.dart';
import 'password_coordinator.dart';
import 'password_server.dart';

/// Tela de senha da conta lembrada (005 US5): mesma foto e nome da boas-vindas, só a senha; as
/// mesmas regras do login (bloqueio, mensagem única). Conta só de Google/Apple mostra o botão do
/// provedor no lugar da senha.
class PasswordViewModel extends ChangeNotifier with SafeChangeNotifier, InterScreenController {
  PasswordViewModel({
    required this.account,
    required PasswordServer server,
    required PasswordCoordinator coordinator,
    this.reason,
    this.avatarImage,
  })  : _server = server,
        _coordinator = coordinator;

  final RememberedAccount account;
  final PasswordServer _server;
  final PasswordCoordinator _coordinator;

  /// Aviso no topo (ex.: "Sua sessão terminou…").
  final String? reason;

  /// Foto da conta (endereço absoluto montado pela Factory).
  final ImageProvider? avatarImage;

  String _password = '';
  String? _error;
  bool _isLoading = false;

  bool get usesProvider => account.provider != AuthProvider.password;
  String? get error => _error;
  String get greeting => 'Olá de novo, ${account.name.split(' ').first}';

  void onPassword(String v) {
    _password = v;
    _error = null;
    notifyListeners();
  }

  Future<void> submit() async {
    if (_isLoading) return;
    final invalid = Validators.password(_password);
    if (invalid != null) {
      _error = invalid;
      notifyListeners();
      return;
    }
    await _run(() => _server.login(identifier: account.loginHint, password: _password));
  }

  Future<void> continueWithProvider() async {
    if (_isLoading || !await _coordinator.authorize(account.provider)) return;
    await _run(() => _server.external(account.provider));
  }

  Future<void> _run(Future<User> Function() action) async {
    _isLoading = true;
    _error = null;
    notifyListeners();
    final error = await runBlocking(InterScreenTexts.login, action,
        (User user) => afterRecovery(() => _coordinator.signedIn(user)),
        isRead: false);
    _isLoading = false;
    if (error != null) _error = ErrorCatalog.resolve(error).title;
    notifyListeners();
  }

  Future<void> forgotPassword() async {
    final message = await _coordinator.openRecovery(account.loginHint);
    if (message != null) _coordinator.showInfo(message);
  }

  void useAnotherAccount() => _coordinator.useAnotherAccount();

  AvatarViewModel get avatar => AvatarViewModel(
      initials: account.initials, image: avatarImage, size: AvatarSize.large, semanticLabel: 'Foto de ${account.name}');

  AppTextFieldViewModel get passwordField =>
      AppTextFieldFactory.password(errorText: _error, isEnabled: !_isLoading, onChanged: onPassword, onSubmitted: (_) => submit());
  ActionButtonViewModel get submitButton =>
      ActionButtonFactory.primary(label: 'Entrar', isLoading: _isLoading, onPressed: submit);
  ProviderButtonViewModel get providerButton => account.provider == AuthProvider.apple
      ? ProviderButtonFactory.apple(onPressed: continueWithProvider, isLoading: _isLoading)
      : ProviderButtonFactory.google(onPressed: continueWithProvider, isLoading: _isLoading);
}
