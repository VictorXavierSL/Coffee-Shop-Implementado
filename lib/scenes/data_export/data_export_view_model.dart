import 'package:core/core.dart';
import 'package:design_system/design_system.dart';
import 'package:flutter/foundation.dart';

import '../../app/inter_screens/error_catalog.dart';
import '../../app/safe_change_notifier.dart';
import 'data_export_coordinator.dart';
import 'data_export_server.dart';

/// "Baixar meus dados" (021-B, US4): um JSON formatado; senha (ou autorização simulada); 1 por hora.
class DataExportViewModel extends ChangeNotifier with SafeChangeNotifier {
  DataExportViewModel({required DataExportServer server, required DataExportCoordinator coordinator})
      : _server = server,
        _coordinator = coordinator;

  final DataExportServer _server;
  final DataExportCoordinator _coordinator;

  static const intro = 'Você recebe um arquivo JSON com o seu perfil, endereço, cartões (só os 4 últimos '
      'dígitos), pedidos, pagamentos, avaliações, favoritos, notificações, cupons e aceites dos termos.';
  static const wrongPassword = 'Senha incorreta';
  static const done = 'Seus dados foram baixados.';

  String _password = '';
  String? _passwordError;
  bool _busy = false;

  bool get needsPassword => _server.hasPassword;
  bool get isBusy => _busy;

  void onPassword(String v) {
    _password = v;
    if (_passwordError != null) {
      _passwordError = null;
      notifyListeners();
    }
  }

  Future<void> export() async {
    if (_busy) return;
    if (needsPassword && _password.isEmpty) {
      _passwordError = 'Digite a sua senha';
      notifyListeners();
      return;
    }
    _busy = true;
    notifyListeners();
    try {
      await _server.exportAndSave(password: needsPassword ? _password : null);
      _coordinator.showMessage(AppMessageFactory.success(done));
      _coordinator.close();
    } on ApiException catch (e) {
      if (e.statusCode == 401) {
        _coordinator.sessionExpired();
      } else if (e.code == 'validation_error') {
        _passwordError = wrongPassword;
      } else if (e.code == 'export_too_soon') {
        _coordinator.showMessage(AppMessageFactory.info(e.message));
      } else {
        _coordinator.showMessage(AppMessageFactory.error(ErrorCatalog.resolve(e).title));
      }
    } finally {
      _busy = false;
      notifyListeners();
    }
  }

  TopBarViewModel get topBar => TopBarFactory.back(title: 'Baixar meus dados', onBack: _coordinator.close);

  AppTextFieldViewModel get passwordField => AppTextFieldFactory.password(
      label: 'Senha', hint: 'Confirme com a sua senha', errorText: _passwordError, onChanged: onPassword);

  ActionButtonViewModel get button =>
      ActionButtonFactory.primary(label: 'Baixar meus dados', isLoading: _busy, onPressed: export);
}
