import 'package:core/core.dart';
import 'package:design_system/design_system.dart';
import 'package:flutter/foundation.dart';

import '../../app/inter_screens/error_catalog.dart';
import '../../app/inter_screens/inter_screen_controller.dart';
import '../../app/inter_screens/inter_screen_texts.dart';
import '../../app/safe_change_notifier.dart';
import 'address_form_coordinator.dart';
import 'address_form_server.dart';

/// Cadastro do endereço de entrega (014-A): CEP → rua e setor pelo serviço de CEP (ou digitados,
/// no plano B), quadra, lote, complemento e referência. Só Palmas-TO.
class AddressFormViewModel extends ChangeNotifier with SafeChangeNotifier, InterScreenController {
  AddressFormViewModel({
    required AddressFormServer server,
    required AddressFormCoordinator coordinator,
    required this.firstAccess,
  })  : _server = server,
        _coordinator = coordinator {
    final a = server.current;
    if (a != null) {
      _cep = a.cepLabel;
      _street = a.street;
      _district = a.district;
      _block = a.block;
      _lot = a.lot;
      _complement = a.complement ?? '';
      _reference = a.reference ?? '';
      _cepOk = true;
    }
  }

  final AddressFormServer _server;
  final AddressFormCoordinator _coordinator;

  /// Primeiro acesso (conta sem endereço): sem "Voltar", e o texto explica o porquê.
  final bool firstAccess;

  String _cep = '';
  String _street = '';
  String _district = '';
  String _block = '';
  String _lot = '';
  String _complement = '';
  String _reference = '';
  bool _cepOk = false;
  String? _cepError;
  String? _cepNote;
  String? _formError;
  final Map<String, String> _fieldErrors = {};
  bool _isSaving = false;

  /// Muda quando o CEP preenche rua e setor: a View recria esses campos com o valor novo.
  int fillGeneration = 0;

  String get cep => _cep;
  String get street => _street;
  String get district => _district;
  bool get cepOk => _cepOk;
  bool get isLookingUp => isCompactLoading('cep');
  String? get cepNote => _cepNote;
  String? get formError => _formError;

  static String? digitsOf(String value) {
    final d = value.replaceAll('-', '').trim();
    return RegExp(r'^\d{8}$').hasMatch(d) ? d : null;
  }

  void onCepChanged(String value) {
    _cep = value.trim();
    _cepError = null;
    _cepNote = null;
    _formError = null;
    final digits = digitsOf(_cep);
    _cepOk = false;
    notifyListeners();
    if (digits != null) lookup(digits);
  }

  Future<void> lookup(String digits) async {
    final error = await runCompact('cep', () => _server.lookup(digits), (CepResult r) {
      _cepOk = true;
      if (r.street != null) _street = r.street!;
      if (r.district != null) _district = r.district!;
      _cepNote = r.fromFallback
          ? InterScreenTexts.cepFallback
          : (r.street == null ? 'CEP geral de Palmas: digite a rua e o setor.' : null);
      fillGeneration++;
      notifyListeners();
    });
    if (error != null) {
      _cepOk = false;
      _cepError = ErrorCatalog.resolve(error).title;
      notifyListeners();
    }
  }

  void onStreet(String v) => _set(() => _street = v, 'street');
  void onDistrict(String v) => _set(() => _district = v, 'district');
  void onBlock(String v) => _set(() => _block = v, 'block');
  void onLot(String v) => _set(() => _lot = v, 'lot');
  void onComplement(String v) => _set(() => _complement = v, 'complement');
  void onReference(String v) => _set(() => _reference = v, 'reference');

  void _set(VoidCallback change, String field) {
    change();
    _fieldErrors.remove(field);
    _formError = null;
    notifyListeners();
  }

  /// Mesmas regras do servidor (014-A R5), para avisar antes de enviar.
  static final _addressText = RegExp(r'^[\p{L}\p{N} .,\-/º°ª]+$', unicode: true);
  static final _blockText = RegExp(r'^[\p{L}\p{N} \-]+$', unicode: true);
  static final _lotText = RegExp(r'^[\p{L}\p{N}\-]+$', unicode: true);

  static String? _check(String value, int min, int max, RegExp allowed, String label) {
    final v = value.trim();
    if (v.isEmpty) return 'Informe $label.';
    if (v.length < min || v.length > max) return '$label: de $min a $max caracteres.';
    if (!allowed.hasMatch(v)) return 'Use só letras, números e pontuação simples.';
    return null;
  }

  bool get canSave => _cepOk && !_isSaving;

  Future<void> save() async {
    if (!canSave) return;
    _fieldErrors
      ..clear()
      ..addAll({
        if (_check(_street, 2, 120, _addressText, 'a rua') case final e?) 'street': e,
        if (_check(_district, 2, 80, _addressText, 'o setor') case final e?) 'district': e,
        if (_check(_block, 1, 30, _blockText, 'a quadra') case final e?) 'block': e,
        if (_check(_lot, 1, 10, _lotText, 'o lote') case final e?) 'lot': e,
        if (_complement.length > 80) 'complement': 'Complemento: até 80 caracteres.',
        if (_reference.length > 120) 'reference': 'Referência: até 120 caracteres.',
      });
    if (_fieldErrors.isNotEmpty) {
      notifyListeners();
      return;
    }
    final address = DeliveryAddress(
      cep: digitsOf(_cep)!,
      street: _street.trim(),
      district: _district.trim(),
      block: _block.trim(),
      lot: _lot.trim(),
      complement: _complement.trim().isEmpty ? null : _complement.trim(),
      reference: _reference.trim().isEmpty ? null : _reference.trim(),
      formatted: '',
    );
    _isSaving = true;
    notifyListeners();
    final error = await runBlocking(InterScreenTexts.savingAddress, () => _server.save(address),
        (User user) => afterRecovery(() => _coordinator.saved(user)),
        isRead: false);
    _isSaving = false;
    if (error != null) {
      final fields = (error.details?['fields'] as List?) ?? const [];
      for (final f in fields) {
        if (f is Map && f['field'] is String) _fieldErrors[f['field'] as String] = 'Confira este campo.';
      }
      if (error.code == 'outside_service_area' || error.code == 'cep_not_found' || error.code == 'invalid_cep') {
        _cepError = ErrorCatalog.resolve(error).title;
        _cepOk = false;
      } else {
        _formError = ErrorCatalog.resolve(error).title;
      }
    }
    notifyListeners();
  }

  void close() => _coordinator.close();

  /// "Sair da conta": no primeiro acesso, a única saída da tela, sem pular o endereço (014 US1).
  /// O logout apaga a sessão local mesmo se o servidor não responder.
  Future<void> logout() async {
    await _server.logout();
    _coordinator.loggedOut();
  }

  // ------------------------------------------------------------------- campos do DS

  AppTextFieldViewModel get cepField => AppTextFieldFactory.number(
      label: 'CEP', hint: '77000-000', initialValue: _cep, errorText: _cepError, onChanged: onCepChanged);
  AppTextFieldViewModel get streetField => AppTextFieldFactory.text(
      label: 'Rua ou avenida', initialValue: _street, errorText: _fieldErrors['street'], isEnabled: _cepOk, onChanged: onStreet);
  AppTextFieldViewModel get districtField => AppTextFieldFactory.text(
      label: 'Setor', initialValue: _district, errorText: _fieldErrors['district'], isEnabled: _cepOk, onChanged: onDistrict);
  AppTextFieldViewModel get blockField => AppTextFieldFactory.text(
      label: 'Quadra', hint: 'Quadra 104 Norte', initialValue: _block, errorText: _fieldErrors['block'], isEnabled: _cepOk, onChanged: onBlock);
  AppTextFieldViewModel get lotField => AppTextFieldFactory.text(
      label: 'Lote', hint: '10', initialValue: _lot, errorText: _fieldErrors['lot'], isEnabled: _cepOk, onChanged: onLot);
  AppTextFieldViewModel get complementField => AppTextFieldFactory.text(
      label: 'Complemento (opcional)', initialValue: _complement, errorText: _fieldErrors['complement'], isEnabled: _cepOk, onChanged: onComplement);
  AppTextFieldViewModel get referenceField => AppTextFieldFactory.text(
      label: 'Ponto de referência (opcional)', initialValue: _reference, errorText: _fieldErrors['reference'], isEnabled: _cepOk, onChanged: onReference);

  ActionButtonViewModel get saveButton => ActionButtonFactory.primary(
      label: 'Salvar endereço', isLoading: _isSaving, isEnabled: canSave || _isSaving, onPressed: save);
}
