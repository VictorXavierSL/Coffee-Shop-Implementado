import 'package:core/core.dart';
import 'package:design_system/design_system.dart';
import 'package:flutter/foundation.dart';

import '../../app/inter_screens/error_catalog.dart';
import '../../app/inter_screens/inter_screen_controller.dart';
import '../../app/inter_screens/inter_screen_texts.dart';
import '../../app/safe_change_notifier.dart';
import 'register_coordinator.dart';
import 'register_server.dart';

/// Etapas visíveis depois do cadastro (005 US2): cada uma fica ao menos [RegisterViewModel.stageDuration].
enum RegisterStage { form, confirming, confirmed }

/// Cadastro (005 US2): nome, usuário, e-mail, senha com os requisitos, foto opcional e o aceite
/// dos Termos e da Política (021-A). Confirmação do e-mail **simulada** (aprovada na hora).
class RegisterViewModel extends ChangeNotifier with SafeChangeNotifier, InterScreenController {
  RegisterViewModel({
    required RegisterServer server,
    required RegisterCoordinator coordinator,
    this.stageDuration = const Duration(milliseconds: 600),
  })  : _server = server,
        _coordinator = coordinator;

  final RegisterServer _server;
  final RegisterCoordinator _coordinator;
  final Duration stageDuration;

  String _name = '';
  String _username = '';
  String _email = '';
  String _password = '';
  bool _accepted = false;
  PickedPhoto? _photo;
  final Map<String, String> _errors = {};
  String? _formError;
  bool _isLoading = false;
  RegisterStage _stage = RegisterStage.form;

  RegisterStage get stage => _stage;
  bool get accepted => _accepted;
  String? get formError => _formError;
  String? get photoError => _errors['photo'];
  Uint8List? get photoBytes => _photo == null ? null : Uint8List.fromList(_photo!.bytes);
  String get initials => AvatarFactory.initialsOf(_name.isEmpty ? '?' : _name);
  bool get canSubmit =>
      _name.trim().isNotEmpty && _username.isNotEmpty && _email.isNotEmpty && _password.isNotEmpty && _accepted && !_isLoading;

  String? get stageLabel => switch (_stage) {
        RegisterStage.form => null,
        RegisterStage.confirming => InterScreenTexts.confirmingEmail,
        RegisterStage.confirmed => InterScreenTexts.emailConfirmed,
      };

  void _set(String field, VoidCallback change) {
    change();
    _errors.remove(field);
    _formError = null;
    notifyListeners();
  }

  void onName(String v) => _set('name', () => _name = v);
  void onUsername(String v) => _set('username', () => _username = v.trim().toLowerCase());
  void onEmail(String v) => _set('email', () => _email = v.trim());
  void onPassword(String v) => _set('password', () => _password = v);
  void onAccepted(bool? v) => _set('terms', () => _accepted = v ?? !_accepted);

  Future<void> pickPhoto({bool camera = false}) async {
    try {
      final photo = await _server.pickPhoto(camera: camera);
      if (photo == null) return;
      if (photo.bytes.length > 5 * 1024 * 1024) {
        _errors['photo'] = InterScreenTexts.avatarTooLarge;
      } else {
        _photo = photo;
        _errors.remove('photo');
      }
    } on Object {
      _errors['photo'] = InterScreenTexts.avatarUnsupported;
    }
    notifyListeners();
  }

  void removePhoto() {
    _photo = null;
    notifyListeners();
  }

  void openTerms() => _coordinator.openDocument(LegalType.terms);
  void openPrivacy() => _coordinator.openDocument(LegalType.privacy);
  void back() => _coordinator.back();

  Future<void> submit() async {
    if (!canSubmit) return;
    _errors
      ..clear()
      ..addAll({
        if (Validators.name(_name) case final e?) 'name': e,
        if (Validators.username(_username) case final e?) 'username': e,
        if (Validators.email(_email) case final e?) 'email': e,
        if (Validators.newPassword(_password) case final e?) 'password': e,
      });
    if (_errors.isNotEmpty) {
      notifyListeners();
      return;
    }
    _isLoading = true;
    notifyListeners();
    final error = await runBlocking(InterScreenTexts.register, () async {
      final versions = await _server.currentVersions();
      return _server.register(
          name: _name.trim(), username: _username, email: _email, password: _password, acceptedTerms: versions);
    }, (AuthResult result) => _afterRegister(result.session.user), isRead: false);
    _isLoading = false;
    if (error != null) _showError(error);
    notifyListeners();
  }

  Future<void> _afterRegister(User user) async {
    var current = user;
    final photo = _photo;
    if (photo != null) {
      try {
        current = await _server.uploadAvatar(photo);
      } on ApiException catch (e) {
        // A conta já existe: a foto pode ser trocada depois, no perfil (010).
        _coordinator.showError(ErrorCatalog.resolve(e).title == InterScreenTexts.unexpectedTitle
            ? (e.statusCode == 413 ? InterScreenTexts.avatarTooLarge : InterScreenTexts.avatarUnsupported)
            : ErrorCatalog.resolve(e).title);
      }
    }
    _stage = RegisterStage.confirming;
    notifyListeners();
    await Future<void>.delayed(stageDuration);
    _stage = RegisterStage.confirmed;
    notifyListeners();
    await Future<void>.delayed(stageDuration);
    afterRecovery(() => _coordinator.registered(current));
  }

  void _showError(ApiException error) {
    switch (error.code) {
      case 'email_taken':
        _errors['email'] = InterScreenTexts.emailTaken;
      case 'username_taken':
        _errors['username'] = InterScreenTexts.usernameTaken;
      case 'terms_outdated':
        // Saiu uma versão nova enquanto a pessoa preenchia (021-A US1): desmarca o aceite e pede
        // para ler e marcar de novo; o próximo envio já leva as versões vigentes.
        _accepted = false;
        _formError = InterScreenTexts.termsOutdated;
      case 'validation_error':
        final fields = (error.details?['fields'] as List?) ?? const [];
        for (final f in fields.whereType<Map>()) {
          final name = f['field'];
          if (name is String) _errors[name.startsWith('acceptedTerms') ? 'terms' : name] = InterScreenTexts.validation;
        }
        _formError = InterScreenTexts.validation;
      default:
        _formError = ErrorCatalog.resolve(error).title;
    }
  }

  // ------------------------------------------------------------------- campos do DS

  AppTextFieldViewModel get nameField =>
      AppTextFieldFactory.text(label: 'Nome', hint: 'Seu nome completo', errorText: _errors['name'], isEnabled: !_isLoading, onChanged: onName);
  AppTextFieldViewModel get usernameField => AppTextFieldFactory.text(
      label: 'Nome de usuário', hint: 'ex.: joana.prado', errorText: _errors['username'], isEnabled: !_isLoading, onChanged: onUsername);
  AppTextFieldViewModel get emailField =>
      AppTextFieldFactory.email(errorText: _errors['email'], isEnabled: !_isLoading, onChanged: onEmail);
  AppTextFieldViewModel get passwordField => AppTextFieldFactory.password(
      hint: 'Crie uma senha', errorText: _errors['password'], isEnabled: !_isLoading, onChanged: onPassword, onSubmitted: (_) => submit());
  PasswordRulesViewModel get passwordRules => PasswordRulesFactory.forPassword(_password);
  ActionButtonViewModel get submitButton => ActionButtonFactory.primary(
      label: 'Criar conta', isLoading: _isLoading, isEnabled: canSubmit || _isLoading, onPressed: submit);
}
