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
    await _openMap(address);
  }

  /// `PUT /me/address` (com ou sem ponto).
  Future<void> _persist(DeliveryAddress address) async {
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
        _pending = null;
      } else if (error.code == 'no_route' && onMapStep) {
        _mapError = ErrorCatalog.resolve(error).title;
      } else {
        _formError = ErrorCatalog.resolve(error).title;
      }
    }
    notifyListeners();
  }

  // ------------------------------------------------------------ 014-B: passo do mapa

  /// Endereço validado esperando o ponto (passo do mapa aberto).
  DeliveryAddress? _pending;
  AddressLocation? _location;
  MapPoint? _pin;
  RoutePreview? _preview;
  String? _mapError;
  int _previewSeq = 0;
  bool _mapDown = false;

  /// O passo do mapa está aberto.
  bool get onMapStep => _pending != null;
  AddressLocation? get location => _location;
  MapPoint? get pin => _pin;
  RoutePreview? get routePreview => _preview;
  String? get mapError => _mapError;

  /// Sem imagens (serviço fora ou plano B): mapa simplificado e salvar com o ponto pendente.
  bool get mapDown => _mapDown || _location?.tileUrl == null;

  /// Abre o passo do mapa. Serviço fora → salva pendente, sem tela de erro (FR-011 da 008).
  Future<void> _openMap(DeliveryAddress address) async {
    final AddressLocation location;
    try {
      location = await _server.locate(address);
    } on ApiException catch (e) {
      if (e.code == 'outside_service_area' || e.code == 'cep_not_found' || e.code == 'invalid_cep') {
        _cepError = ErrorCatalog.resolve(e).title;
        _cepOk = false;
        notifyListeners();
        return;
      }
      return _persist(address);
    } on Object {
      return _persist(address);
    }
    _pending = address;
    _location = location;
    _pin = location.point;
    _mapDown = false;
    notifyListeners();
    await onPinMoved(location.point);
  }

  /// O pino parou: pede a prévia; respostas atrasadas são descartadas.
  Future<void> onPinMoved(MapPoint point) async {
    _pin = point;
    final seq = ++_previewSeq;
    _mapError = null;
    notifyListeners();
    try {
      final preview = await _server.preview(point);
      if (seq != _previewSeq) return;
      _preview = preview;
    } on ApiException catch (e) {
      if (seq != _previewSeq) return;
      _preview = null;
      if (e.code == 'no_route') {
        _mapError = 'Não achamos um caminho até este ponto. Arraste o pino para a rua.';
      } else if (e.code == 'outside_service_area') {
        _mapError = 'Entregamos apenas em Palmas - TO. Arraste o pino para dentro da cidade.';
      } else {
        _mapDown = true;
      }
    } on Object {
      if (seq != _previewSeq) return;
      _mapDown = true;
    }
    notifyListeners();
  }

  /// "Confirmar endereço" com o ponto; com o mapa fora, salva com o ponto pendente.
  Future<void> confirmPoint() async {
    final address = _pending;
    if (address == null) return;
    if (mapDown) return _persist(address);
    if (_pin == null || _preview == null) return;
    await _persist(address.withPoint(_pin));
  }

  /// Volta do mapa ao formulário.
  void backToForm() {
    _pending = null;
    _preview = null;
    _mapError = null;
    _previewSeq++;
    notifyListeners();
  }

  bool get canConfirm => onMapStep && !_isSaving && (mapDown || (_preview != null && _mapError == null));

  MapSummaryViewModel? get mapSummary {
    final p = _preview;
    if (p == null) return null;
    return MapSummaryFactory.make(
        stage: 'Taxa de entrega: ${_money(p.deliveryFee)}', distanceMeters: p.distanceMeters, etaMinutes: null);
  }

  static String _money(double v) => 'R\$ ${v.toStringAsFixed(2).replaceAll('.', ',')}';

  SimpleMapViewModel get simpleMap {
    GeoXY xy(MapPoint p) => (lat: p.lat, lng: p.lng);
    const store = (lat: -10.1845, lng: -48.3336);
    final pin = _pin;
    if (pin == null) return SimpleMapFactory.pickUp(store: store);
    return SimpleMapViewModel(
      store: store,
      destination: xy(pin),
      route: [for (final p in _preview?.route.points ?? const <MapPoint>[]) xy(p)],
      notice: 'Mapa indisponível agora. Salve o endereço e confirme o ponto depois.',
    );
  }

  ActionButtonViewModel get confirmButton => ActionButtonFactory.primary(
      label: mapDown ? 'Salvar endereço' : 'Confirmar endereço',
      isLoading: _isSaving,
      isEnabled: canConfirm || _isSaving,
      onPressed: confirmPoint);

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
