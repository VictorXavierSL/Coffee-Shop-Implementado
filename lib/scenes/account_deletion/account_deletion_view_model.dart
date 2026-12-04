import 'package:core/core.dart';
import 'package:design_system/design_system.dart';
import 'package:flutter/foundation.dart';

import '../../app/inter_screens/error_catalog.dart';
import '../../app/inter_screens/inter_screen_controller.dart';
import '../../app/inter_screens/inter_screen_priority.dart';
import '../../app/inter_screens/inter_screen_texts.dart';
import '../../app/safe_change_notifier.dart';
import 'account_deletion_coordinator.dart';
import 'account_deletion_server.dart';

/// "Excluir conta" (021-B, US5): o que apaga e o que guarda, senha ou "EXCLUIR", recusas do
/// servidor, segunda confirmação e volta ao login esquecendo a conta lembrada.
class AccountDeletionViewModel extends ChangeNotifier with SafeChangeNotifier, InterScreenController {
  AccountDeletionViewModel({required AccountDeletionServer server, required AccountDeletionCoordinator coordinator})
      : _server = server,
        _coordinator = coordinator;

  final AccountDeletionServer _server;
  final AccountDeletionCoordinator _coordinator;

  static const inProgress =
      'Você tem um pedido em andamento. Espere a entrega ou cancele o pedido antes de excluir a conta.';
  static const wrongPassword = 'Senha incorreta';
  static const wrongWord = 'Digite EXCLUIR para confirmar';

  AccountDeletionPreview? _preview;
  String _secret = '';
  String? _secretError;
  bool _acceptRefundLoss = false;
  bool _busy = false;

  AccountDeletionPreview? get preview => _preview;
  bool get acceptRefundLoss => _acceptRefundLoss;
  bool get isBusy => _busy;

  String? get refundLabel {
    final r = _preview?.refundAvailable;
    return r == null ? null : 'Abro mão do reembolso de ${Formatters.money(r.toDouble())}';
  }

  bool get canDelete {
    final p = _preview;
    if (p == null || p.orderInProgress || _busy || _secret.trim().isEmpty) return false;
    return p.refundAvailable == null || _acceptRefundLoss;
  }

  Future<void> load() =>
      runBlocking(InterScreenTexts.accountDeletion, _server.preview, (AccountDeletionPreview p) {
        _preview = p;
        notifyListeners();
      });

  void onSecret(String v) {
    _secret = v;
    _secretError = null;
    notifyListeners();
  }

  void onAcceptRefundLoss(bool v) {
    _acceptRefundLoss = v;
    notifyListeners();
  }

  Future<void> delete() async {
    final p = _preview;
    if (p == null || !canDelete) return;
    if (!await _coordinator.confirmFinal()) return;
    _busy = true;
    notifyListeners();
    try {
      await _server.delete(
        password: p.confirmWithPassword ? _secret : null,
        word: p.confirmWithPassword ? null : _secret,
        acceptRefundLoss: _acceptRefundLoss,
      );
      await _server.forgetLocally();
      _coordinator.deleted();
    } on ApiException catch (e) {
      if (e.statusCode == 401) {
        _coordinator.sessionExpired();
      } else if (e.code == 'validation_error') {
        _secretError = p.confirmWithPassword ? wrongPassword : wrongWord;
      } else if (e.code == 'order_in_progress' || e.code == 'refund_not_accepted' || e.code == 'last_admin') {
        _coordinator.showMessage(AppMessageFactory.error(e.message));
        await load(); // a situação mudou: mostra de novo
      } else {
        _coordinator.showMessage(AppMessageFactory.error(ErrorCatalog.resolve(e).title));
      }
    } finally {
      _busy = false;
      notifyListeners();
    }
  }

  @override
  void onInterScreenAction(InterScreenAction action) {
    switch (action) {
      case InterScreenAction.goLogin:
        _coordinator.sessionExpired();
      case InterScreenAction.goHome || InterScreenAction.goMenu:
        _coordinator.close();
      case _:
        break;
    }
  }

  TopBarViewModel get topBar => TopBarFactory.back(title: 'Excluir conta', onBack: _coordinator.close);

  AppTextFieldViewModel get secretField => (_preview?.confirmWithPassword ?? true)
      ? AppTextFieldFactory.password(label: 'Senha', hint: 'Confirme com a sua senha', errorText: _secretError, onChanged: onSecret)
      : AppTextFieldFactory.text(label: 'Digite EXCLUIR', hint: 'EXCLUIR', errorText: _secretError, onChanged: onSecret, maxLength: 20);

  ActionButtonViewModel get button => ActionButtonFactory.primary(
      label: 'Excluir minha conta', isLoading: _busy, isEnabled: canDelete, onPressed: delete);
}
