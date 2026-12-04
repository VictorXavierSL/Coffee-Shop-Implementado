import 'package:core/core.dart';
import 'package:design_system/design_system.dart';
import 'package:flutter/foundation.dart';

import '../../app/admin_format.dart';
import '../../app/admin_scene.dart';
import '../../app/inter_screens/inter_screen_controller.dart';
import '../../app/inter_screens/inter_screen_priority.dart';
import '../../app/inter_screens/inter_screen_texts.dart';
import '../../app/safe_change_notifier.dart';
import 'admin_fees_coordinator.dart';
import 'admin_fees_server.dart';

/// Taxas (025 US3, FR-005, FR-009): entrega pela distância (base até N km, valor por km e teto,
/// cada um de R$ 0,00 a R$ 50,00, teto ≥ base) e cancelamento depois do preparo (0% a 50%). A senha
/// é pedida a cada salvamento. Os valores valem para pedidos novos; os antigos guardam os seus.
class AdminFeesViewModel extends ChangeNotifier with SafeChangeNotifier, InterScreenController, AdminErrorHandling {
  AdminFeesViewModel({required AdminFeesServer server, required AdminFeesCoordinator coordinator})
      : _server = server,
        _coordinator = coordinator;

  final AdminFeesServer _server;
  final AdminFeesCoordinator _coordinator;

  @override
  AdminSceneCoordinator get adminCoordinator => _coordinator;

  static const maxMoney = 50.0;
  static const wrongPassword = 'Senha incorreta. Nada foi mudado.';

  Fees? _fees;
  bool _saving = false;
  String base = '';
  String baseKm = '';
  String perKm = '';
  String max = '';
  String cancellation = '';
  Map<String, String> _errors = const {};

  Fees? get fees => _fees;
  bool get isReady => _fees != null;
  bool get isSaving => _saving;
  Map<String, String> get errors => _errors;

  Future<void> load() async {
    final error = await runBlocking(InterScreenTexts.adminFees, _server.fees, (Fees f) {
      _fill(f);
      notifyListeners();
    });
    if (error != null) handleAdminError(error);
  }

  void _fill(Fees f) {
    _fees = f;
    base = AdminInput.text(f.deliveryBase);
    baseKm = AdminInput.text(f.deliveryBaseKm, decimals: f.deliveryBaseKm == f.deliveryBaseKm.roundToDouble() ? 0 : 1);
    perKm = AdminInput.text(f.deliveryPerKm);
    max = AdminInput.text(f.deliveryMax);
    cancellation = AdminInput.text(f.cancellationPercent, decimals: 0);
  }

  void setBase(String v) => base = v;
  void setBaseKm(String v) => baseKm = v;
  void setPerKm(String v) => perKm = v;
  void setMax(String v) => max = v;
  void setCancellation(String v) => cancellation = v;

  /// Confere as faixas da FR-005; `null` = algo fora (com os erros nos campos).
  Fees? validate() {
    final e = <String, String>{};
    double? money(String key, String text) {
      final v = AdminInput.number(text);
      if (v == null || v < 0 || v > maxMoney) e[key] = 'De R\$ 0,00 a R\$ 50,00.';
      return v;
    }

    final b = money('base', base);
    final p = money('perKm', perKm);
    final m = money('max', max);
    final km = AdminInput.number(baseKm);
    if (km == null || km < 0 || km > 20) e['baseKm'] = 'De 0 a 20 km.';
    final pct = AdminInput.number(cancellation);
    if (pct == null || pct < 0 || pct > 50) e['cancellation'] = 'De 0% a 50%.';
    if (b != null && m != null && !e.containsKey('base') && !e.containsKey('max') && m < b) e['max'] = 'O teto não pode ser menor que a base.';
    _errors = e;
    if (e.isNotEmpty) return null;
    return Fees(deliveryBase: b!, deliveryBaseKm: km!, deliveryPerKm: p!, deliveryMax: m!, cancellationPercent: pct!);
  }

  Future<void> save() async {
    final fees = validate();
    if (fees == null) {
      notifyListeners();
      return;
    }
    final password = await _coordinator.askPassword();
    if (password == null || password.isEmpty) return;
    _saving = true;
    notifyListeners();
    try {
      _fill(await _server.save(fees, password: password));
      _coordinator.showMessage(AppMessageFactory.success('Taxas salvas. Valem para os pedidos novos.'));
    } on ApiException catch (e) {
      if (e.code == 'reauth_required') {
        _coordinator.showMessage(AppMessageFactory.error(wrongPassword));
      } else {
        handleAdminError(e);
      }
    } finally {
      _saving = false;
      notifyListeners();
    }
  }

  @override
  void onInterScreenAction(InterScreenAction action) => handleAdminInterScreenAction(action);

  // ------------------------------------------------------------- componentes

  TopBarViewModel get topBar => TopBarFactory.back(title: 'Taxas', onBack: _coordinator.close);

  /// "Última mudança: @admin em 04/12 14:30" (US3, cenário 3).
  String get lastChangeLabel {
    final f = _fees;
    if (f == null) return '';
    if (f.updatedAt == null) return 'Valores iniciais da loja (ninguém mudou ainda).';
    return 'Última mudança: ${f.updatedBy == null ? '' : '@${f.updatedBy} '}em ${AdminFormat.dateTime(f.updatedAt!)}';
  }

  /// Exemplo com os valores digitados: "Até 3 km: R$ 5,00. A 6 km: R$ 8,00 (teto R$ 15,00)."
  String get example {
    final b = AdminInput.number(base), km = AdminInput.number(baseKm), p = AdminInput.number(perKm), m = AdminInput.number(max);
    if (b == null || km == null || p == null || m == null) return '';
    final far = km + 3;
    final value = (b + p * 3).clamp(0, m);
    return 'Até ${AdminInput.text(km, decimals: 0)} km: ${Formatters.money(b)}. '
        'A ${AdminInput.text(far, decimals: 0)} km: ${Formatters.money(value.toDouble())} (teto ${Formatters.money(m)}).';
  }

  AppTextFieldViewModel get baseField =>
      AppTextFieldFactory.money(label: 'Entrega até a distância base (R\$)', initialValue: base, errorText: _errors['base'], onChanged: setBase);
  AppTextFieldViewModel get baseKmField =>
      AppTextFieldFactory.money(label: 'Distância base (km)', initialValue: baseKm, errorText: _errors['baseKm'], onChanged: setBaseKm);
  AppTextFieldViewModel get perKmField =>
      AppTextFieldFactory.money(label: 'Valor por km além da base (R\$)', initialValue: perKm, errorText: _errors['perKm'], onChanged: setPerKm);
  AppTextFieldViewModel get maxField =>
      AppTextFieldFactory.money(label: 'Teto da entrega (R\$)', initialValue: max, errorText: _errors['max'], onChanged: setMax);
  AppTextFieldViewModel get cancellationField => AppTextFieldFactory.money(
      label: 'Cancelamento depois do preparo (% dos produtos)',
      initialValue: cancellation,
      errorText: _errors['cancellation'],
      onChanged: setCancellation);

  ActionButtonViewModel get saveButton =>
      ActionButtonFactory.primary(label: 'Salvar taxas', isLoading: _saving, onPressed: _saving ? null : save);
}
