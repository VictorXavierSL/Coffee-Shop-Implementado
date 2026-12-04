import 'package:core/core.dart';
import 'package:design_system/design_system.dart';
import 'package:flutter/foundation.dart';

import '../../app/safe_change_notifier.dart';
import 'card_form_coordinator.dart';
import 'card_form_server.dart';

/// Cadastro de cartão de demonstração (011-A). Número, nome, validade e CVV vivem **só aqui**
/// (nunca gravados nem registrados) e somem quando a tela fecha.
class CardFormViewModel extends ChangeNotifier with SafeChangeNotifier {
  CardFormViewModel({
    required CardFormServer server,
    required CardFormCoordinator coordinator,
    DateTime Function()? now,
  })  : _server = server,
        _coordinator = coordinator,
        _now = now ?? DateTime.now;

  final CardFormServer _server;
  final CardFormCoordinator _coordinator;
  final DateTime Function() _now;

  CardDraft _draft = const CardDraft();
  Map<String, String> _errors = const {};
  bool _saving = false;

  bool get isSaving => _saving;
  Map<String, String> get errors => _errors;
  CardDraft get draft => _draft;

  String get _digits => _draft.number.replaceAll(RegExp(r'[^0-9]'), '');
  CardBrand get brand => _digits.isEmpty ? CardBrand.other : CardFormat.brandOf(_digits);

  void changeNumber(String v) => _change(_draft.copyWith(number: v), 'number');
  void changeHolder(String v) => _change(_draft.copyWith(holderName: v), 'holderName');
  void changeExpiry(String v) => _change(_draft.copyWith(expiry: CardFormat.expiryMask(v)), 'expiry');
  void changeCvv(String v) => _change(_draft.copyWith(cvv: v), 'cvv');

  void _change(CardDraft next, String field) {
    _draft = next;
    if (_errors.containsKey(field)) _errors = {..._errors}..remove(field);
    notifyListeners();
  }

  /// "Salvar cartão": a ajuda local aponta o campo antes de enviar; o servidor decide.
  Future<void> save() async {
    if (_saving) return;
    final local = CardFormat.validate(_draft, _now());
    if (local.isNotEmpty) {
      _errors = local;
      notifyListeners();
      return;
    }
    _saving = true;
    notifyListeners();
    try {
      final card = await _server.create(_draft);
      _draft = const CardDraft();
      _coordinator.saved(card);
    } on ApiException catch (e) {
      switch (e.code) {
        case 'validation_error':
          final fields = (e.details?['fields'] as List?)?.cast<Map>() ?? const [];
          _errors = {
            for (final f in fields) f['field'] as String: CardFormat.messageFor(f['field'] as String, f['rule'] as String),
          };
        case 'card_duplicate':
          _errors = {'number': e.message};
        case 'unauthorized':
          _coordinator.sessionExpired();
        default:
          _coordinator.showMessage(AppMessageFactory.error(e.message));
      }
    } catch (_) {
      _coordinator.showMessage(AppMessageFactory.error('Não foi possível salvar o cartão. Tente novamente.'));
    } finally {
      _saving = false;
      notifyListeners();
    }
  }

  /// Voltar: com algo digitado, pergunta antes de descartar.
  Future<void> leave() async {
    if (_draft.isEmpty || await _coordinator.confirmDiscard()) {
      _draft = const CardDraft();
      _coordinator.close();
    }
  }

  // ------------------------------------- ViewModels dos componentes do DS

  TopBarViewModel get topBar => TopBarFactory.back(title: 'Adicionar cartão', onBack: leave);

  CardPreviewViewModel get preview => CardPreviewFactory.make(
        brand: _digits.isEmpty ? 'other' : brand.apiValue,
        brandLabel: brand.label,
        digits: _digits,
        holder: _draft.holderName,
        expiry: _draft.expiry,
      );

  AppTextFieldViewModel get numberField => AppTextFieldFactory.card(
        kind: AppTextFieldKind.cardNumber,
        label: 'Número do cartão',
        hint: '0000 0000 0000 0000',
        errorText: _errors['number'],
        onChanged: changeNumber,
      );

  AppTextFieldViewModel get holderField => AppTextFieldFactory.text(
        label: 'Nome impresso',
        hint: 'Como está no cartão',
        errorText: _errors['holderName'],
        maxLength: 26,
        onChanged: changeHolder,
      );

  AppTextFieldViewModel get expiryField => AppTextFieldFactory.card(
        kind: AppTextFieldKind.cardExpiry,
        label: 'Validade',
        hint: 'MM/AA',
        errorText: _errors['expiry'],
        onChanged: changeExpiry,
      );

  AppTextFieldViewModel get cvvField => AppTextFieldFactory.card(
        kind: AppTextFieldKind.cardCvv,
        label: 'CVV',
        hint: '3 ou 4 números',
        errorText: _errors['cvv'],
        onChanged: changeCvv,
      );

  ActionButtonViewModel get saveButton => ActionButtonFactory.primary(
        label: _saving ? 'Salvando…' : 'Salvar cartão',
        isEnabled: !_saving,
        onPressed: save,
      );
}
