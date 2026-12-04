import 'package:core/core.dart';
import 'package:design_system/design_system.dart';
import 'package:flutter/foundation.dart';

import '../../app/inter_screens/error_catalog.dart';
import '../../app/inter_screens/inter_screen_controller.dart';
import '../../app/inter_screens/inter_screen_texts.dart';
import '../../app/safe_change_notifier.dart';
import 'profile_edit_coordinator.dart';
import 'profile_edit_server.dart';

/// Edição do perfil (010 US2). Nome e usuário são rascunho (salvar ou descartar); foto e endereço
/// salvam na hora; e-mail e senha têm o próprio botão (R2, R6).
class ProfileEditViewModel extends ChangeNotifier with SafeChangeNotifier, InterScreenController {
  ProfileEditViewModel({
    required User user,
    required ProfileEditServer server,
    required ProfileEditCoordinator coordinator,
  })  : _user = user,
        _name = user.name,
        _username = user.username,
        _server = server,
        _coordinator = coordinator;

  final ProfileEditServer _server;
  final ProfileEditCoordinator _coordinator;

  static const wrongPassword = 'Senha atual incorreta';
  static const emailInUse = 'Este e-mail já está em uso.';
  static const saved = 'Perfil atualizado.';
  static const emailChanged = 'E-mail alterado. Use o novo para entrar.';
  static const passwordChanged = 'Senha alterada. As outras sessões foram encerradas.';

  User _user;
  String _name;
  String _username;
  String _email = '';
  String _emailPassword = '';
  String _currentPassword = '';
  String _newPassword = '';
  bool _saving = false;
  bool _savingEmail = false;
  bool _savingPassword = false;
  bool _touched = false; // algo foi salvo (foto, endereço, e-mail, senha)
  final Map<String, String> _errors = {};

  User get user => _user;
  bool get isSaving => _saving;
  String? errorOf(String field) => _errors[field];

  /// Rascunho diferente do salvo (pede confirmação ao sair).
  bool get hasChanges => _name.trim() != _user.name || _username.trim().toLowerCase() != _user.username;

  void onName(String v) => _set(() => _name = v, 'name');
  void onUsername(String v) => _set(() => _username = v, 'username');
  void onEmail(String v) => _set(() => _email = v, 'email');
  void onEmailPassword(String v) => _set(() => _emailPassword = v, 'password');
  void onCurrentPassword(String v) => _set(() => _currentPassword = v, 'currentPassword');
  void onNewPassword(String v) => _set(() => _newPassword = v, 'newPassword');

  void _set(VoidCallback change, String field) {
    change();
    _errors.remove(field);
    notifyListeners();
  }

  /// Toques repetidos não geram envios duplicados.
  Future<void> save() async {
    if (_saving || !hasChanges) return;
    final name = _name.trim();
    final username = _username.trim().toLowerCase();
    _saving = true;
    notifyListeners();
    try {
      _user = await _server.update(
        name: name != _user.name ? name : null,
        username: username != _user.username ? username : null,
      );
      _name = _user.name;
      _username = _user.username;
      _touched = true;
      _coordinator.showMessage(AppMessageFactory.success(saved));
    } on ApiException catch (e) {
      _handle(e);
    } finally {
      _saving = false;
      notifyListeners();
    }
  }

  Future<void> changeEmail() async {
    if (_savingEmail || _email.trim().isEmpty) return;
    _savingEmail = true;
    notifyListeners();
    try {
      _user = await _server.changeEmail(email: _email.trim(), password: _user.hasPassword ? _emailPassword : null);
      _email = '';
      _emailPassword = '';
      _touched = true;
      _coordinator.showMessage(AppMessageFactory.success(emailChanged));
    } on ApiException catch (e) {
      _handle(e, passwordField: 'password');
    } finally {
      _savingEmail = false;
      notifyListeners();
    }
  }

  Future<void> changePassword() async {
    if (_savingPassword || _newPassword.isEmpty) return;
    _savingPassword = true;
    notifyListeners();
    try {
      await _server.changePassword(
          currentPassword: _user.hasPassword ? _currentPassword : null, newPassword: _newPassword);
      _currentPassword = '';
      _newPassword = '';
      if (!_user.hasPassword) _user = await _server.me();
      _touched = true;
      _coordinator.showMessage(AppMessageFactory.success(passwordChanged));
    } on ApiException catch (e) {
      _handle(e, passwordField: 'currentPassword');
    } finally {
      _savingPassword = false;
      notifyListeners();
    }
  }

  Future<void> changePhoto() async {
    final action = await _coordinator.choosePhoto(hasPhoto: _user.avatarUrl != null);
    if (action == null) return;
    try {
      if (action == PhotoAction.remove) {
        _user = await _server.removeAvatar();
      } else {
        final photo = await _server.pickPhoto(camera: action == PhotoAction.camera);
        if (photo == null) return;
        if (photo.bytes.length > 5 * 1024 * 1024) {
          _coordinator.showMessage(AppMessageFactory.error(InterScreenTexts.avatarTooLarge));
          return;
        }
        _user = await _server.uploadAvatar(photo);
      }
      _touched = true;
      notifyListeners();
    } on ApiException catch (e) {
      _handle(e);
    }
  }

  Future<void> editAddress() async {
    if (!await _coordinator.editAddress()) return;
    try {
      _user = await _server.me();
      _touched = true;
      notifyListeners();
    } on ApiException catch (e) {
      _handle(e);
    }
  }

  /// Voltar: com rascunho, pergunta se descarta.
  Future<void> back() async {
    if (hasChanges && !await _coordinator.confirmDiscard()) return;
    _coordinator.close(_touched ? _user : null);
  }

  void _handle(ApiException e, {String passwordField = 'currentPassword'}) {
    if (e.statusCode == 401) return _coordinator.sessionExpired();
    switch (e.code) {
      case 'username_taken':
        _errors['username'] = InterScreenTexts.usernameTaken;
      case 'email_taken':
        _errors['email'] = emailInUse;
      case 'validation_error':
        final fields = (e.details?['fields'] as List?) ?? const [];
        for (final f in fields.whereType<Map>()) {
          final name = f['field'];
          if (name is! String) continue;
          _errors[name] = f['rule'] == 'invalid' && (name == 'currentPassword' || name == 'password')
              ? wrongPassword
              : InterScreenTexts.validation;
        }
        if (fields.isEmpty) _errors[passwordField] = InterScreenTexts.validation;
      default:
        _coordinator.showMessage(AppMessageFactory.error(ErrorCatalog.resolve(e).title));
    }
    notifyListeners();
  }

  // ---------------------------------------------------------------- derivados

  TopBarViewModel get topBar => TopBarFactory.back(title: 'Editar perfil', onBack: back);

  AppTextFieldViewModel get nameField => AppTextFieldFactory.text(
      label: 'Nome', hint: 'Seu nome completo', initialValue: _name, errorText: _errors['name'], onChanged: onName);
  AppTextFieldViewModel get usernameField => AppTextFieldFactory.text(
      label: 'Nome de usuário', hint: 'ex.: ana.souza', initialValue: _username, errorText: _errors['username'], onChanged: onUsername);
  AppTextFieldViewModel get emailField =>
      AppTextFieldFactory.email(label: 'Novo e-mail', errorText: _errors['email'], onChanged: onEmail);
  AppTextFieldViewModel get emailPasswordField =>
      AppTextFieldFactory.password(label: 'Senha atual', hint: 'Confirme com a sua senha', errorText: _errors['password'], onChanged: onEmailPassword);
  AppTextFieldViewModel get currentPasswordField =>
      AppTextFieldFactory.password(label: 'Senha atual', hint: 'Sua senha de hoje', errorText: _errors['currentPassword'], onChanged: onCurrentPassword);
  AppTextFieldViewModel get newPasswordField =>
      AppTextFieldFactory.password(label: 'Nova senha', hint: 'Crie uma senha', errorText: _errors['newPassword'], onChanged: onNewPassword);
  PasswordRulesViewModel get passwordRules => PasswordRulesFactory.forPassword(_newPassword);

  /// Conta Google/Apple sem senha local: "Criar senha", sem pedir a atual.
  String get passwordTitle => _user.hasPassword ? 'Alterar senha' : 'Criar senha';

  ActionButtonViewModel get saveButton =>
      ActionButtonFactory.primary(label: 'Salvar', isLoading: _saving, isEnabled: hasChanges && !_saving, onPressed: save);
  ActionButtonViewModel get emailButton => ActionButtonFactory.secondary(
      label: 'Alterar e-mail', isLoading: _savingEmail, isEnabled: !_savingEmail, onPressed: changeEmail);
  ActionButtonViewModel get passwordButton => ActionButtonFactory.secondary(
      label: passwordTitle, isLoading: _savingPassword, isEnabled: !_savingPassword, onPressed: changePassword);
}
