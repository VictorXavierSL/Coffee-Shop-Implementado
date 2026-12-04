import 'package:core/core.dart';
import 'package:design_system/design_system.dart';
import 'package:flutter/foundation.dart';

import '../../app/admin_scene.dart';
import '../../app/inter_screens/inter_screen_controller.dart';
import '../../app/inter_screens/inter_screen_priority.dart';
import '../../app/inter_screens/inter_screen_texts.dart';
import '../../app/safe_change_notifier.dart';
import 'admin_coupon_form_coordinator.dart';
import 'admin_coupon_form_server.dart';

/// Formulário do cupom (025 US2): código único, desconto em % ou R$, valor mínimo, validade,
/// regra, público e "só no primeiro pedido", e a compatibilidade por tipo, tamanho e produto,
/// combinada por "e" (nada marcado = todos). Cupom já usado: só encurtar o fim e mudar a regra;
/// mostra os usos e o desconto concedido.
class AdminCouponFormViewModel extends ChangeNotifier with SafeChangeNotifier, InterScreenController, AdminErrorHandling {
  AdminCouponFormViewModel({
    required this.couponId,
    required AdminCouponFormServer server,
    required AdminCouponFormCoordinator coordinator,
    DateTime Function()? now,
  })  : _server = server,
        _coordinator = coordinator,
        _now = now ?? DateTime.now;

  final String? couponId;
  final AdminCouponFormServer _server;
  final AdminCouponFormCoordinator _coordinator;
  final DateTime Function() _now;

  @override
  AdminSceneCoordinator get adminCoordinator => _coordinator;

  static const noActiveProduct = 'Nenhum produto ativo atende a estas restrições: o cupom não vai valer para nada.';

  bool _ready = false;
  bool _saving = false;
  AdminCoupon? _coupon;
  List<AdminCategory> _categories = const [];
  List<AdminProduct> _products = const [];

  String code = '';
  String kind = 'percent';
  String value = '';
  String minTotal = '';
  String startsAt = '';
  String endsAt = '';
  String rule = '';
  bool isPublic = true;
  bool firstOrderOnly = false;
  final Set<String> categories = {};
  final Set<String> sizes = {};
  final Set<String> products = {};
  Map<String, String> _errors = const {};

  bool get isReady => _ready;
  bool get isNew => couponId == null;
  bool get isLocked => _coupon?.locked ?? false;
  bool get isSaving => _saving;
  Map<String, String> get errors => _errors;

  Future<void> load() async {
    final error = await runBlocking(InterScreenTexts.adminCoupons, () => _server.load(couponId),
        ((AdminCoupon?, List<AdminCategory>, List<AdminProduct>) r) {
      _categories = r.$2;
      _products = r.$3;
      final c = r.$1;
      if (c != null) {
        _fill(c);
      } else {
        startsAt = AdminInput.dateText(_now());
        endsAt = AdminInput.dateText(_now().add(const Duration(days: 30)));
      }
      _ready = true;
      notifyListeners();
    });
    if (error != null) handleAdminError(error);
  }

  void _fill(AdminCoupon c) {
    _coupon = c;
    code = c.code;
    kind = c.kind;
    value = AdminInput.text(c.value, decimals: c.kind == 'percent' ? 0 : 2);
    minTotal = c.minProductsTotal == null ? '' : AdminInput.text(c.minProductsTotal!);
    startsAt = AdminInput.dateText(c.startsAt);
    endsAt = AdminInput.dateText(c.endsAt);
    rule = c.rule;
    isPublic = c.isPublic;
    firstOrderOnly = c.firstOrderOnly;
    categories
      ..clear()
      ..addAll(c.compatibility.categories);
    sizes
      ..clear()
      ..addAll(c.compatibility.sizes);
    products
      ..clear()
      ..addAll(c.compatibility.products);
  }

  void setCode(String v) => code = v;
  void setValue(String v) => value = v;
  void setMinTotal(String v) => minTotal = v;
  void setStartsAt(String v) => startsAt = v;
  void setEndsAt(String v) => endsAt = v;
  void setRule(String v) => rule = v;

  void selectKind(String k) {
    kind = k;
    notifyListeners();
  }

  void togglePublic() {
    isPublic = !isPublic;
    notifyListeners();
  }

  void toggleFirstOrder() {
    firstOrderOnly = !firstOrderOnly;
    notifyListeners();
  }

  void _toggle(Set<String> set, String id) {
    if (isLocked) return;
    if (!set.remove(id)) set.add(id);
    notifyListeners();
  }

  void toggleCategory(String id) => _toggle(categories, id);
  void toggleSize(String id) => _toggle(sizes, id);
  void toggleProduct(String id) => _toggle(products, id);

  /// Algum produto ativo atende a todas as restrições marcadas?
  bool get hasActiveMatch {
    if (categories.isEmpty && sizes.isEmpty && products.isEmpty) return true;
    return _products.any((p) =>
        p.status == ProductStatus.active &&
        (categories.isEmpty || categories.contains(p.categoryId)) &&
        (products.isEmpty || products.contains(p.id)) &&
        (sizes.isEmpty || p.sizes.any((s) => sizes.contains(s.code))));
  }

  /// Corpo do salvamento. Travado: só o fim e a regra (o servidor recusa o resto com
  /// `409 coupon_locked`).
  Json? buildBody() {
    final e = <String, String>{};
    final starts = AdminInput.date(startsAt);
    final endDay = AdminInput.date(endsAt);
    final ends = endDay?.add(const Duration(hours: 23, minutes: 59, seconds: 59));
    if (ends == null) e['endsAt'] = 'Use dd/mm/aaaa.';
    if (rule.trim().isEmpty) e['rule'] = 'Escreva a regra.';
    if (!isLocked) {
      if (!RegExp(r'^[A-Z0-9]{4,20}$').hasMatch(code.replaceAll(RegExp(r'\s+'), '').toUpperCase())) {
        e['code'] = 'De 4 a 20 letras e números, sem acento.';
      }
      final v = AdminInput.number(value);
      if (v == null || v <= 0 || (kind == 'percent' && v > 100)) e['value'] = kind == 'percent' ? 'De 1 a 100.' : 'Maior que zero.';
      if (minTotal.trim().isNotEmpty && (AdminInput.number(minTotal) ?? 0) <= 0) e['min'] = 'Maior que zero ou vazio.';
      if (starts == null) e['startsAt'] = 'Use dd/mm/aaaa.';
      if (starts != null && ends != null && !ends.isAfter(starts)) e['endsAt'] = 'O fim vem depois do início.';
    }
    _errors = e;
    if (e.isNotEmpty) return null;
    final endIso = ends!.toUtc().toIso8601String();
    if (isLocked) {
      // Mesmo dia do fim guardado: o fim não muda (o fim do dia passaria do guardado e o servidor
      // recusaria como "estender").
      final original = _coupon!.endsAt;
      final same = AdminInput.dateText(original) == AdminInput.dateText(ends);
      return {if (!same) 'endsAt': endIso, 'rule': rule.trim()};
    }
    return {
      'code': code.replaceAll(RegExp(r'\s+'), '').toUpperCase(),
      'kind': kind,
      'value': AdminInput.number(value),
      'minProductsTotal': minTotal.trim().isEmpty ? null : AdminInput.number(minTotal),
      'startsAt': starts!.toUtc().toIso8601String(),
      'endsAt': endIso,
      'rule': rule.trim(),
      'isPublic': isPublic,
      'firstOrderOnly': firstOrderOnly,
      'compatibility': {
        'categories': categories.toList(),
        'sizes': sizes.toList(),
        'products': products.toList(),
      },
    };
  }

  Future<void> save() async {
    final body = buildBody();
    if (body == null) {
      notifyListeners();
      _coordinator.showMessage(AppMessageFactory.error('Confira os campos marcados.'));
      return;
    }
    _saving = true;
    notifyListeners();
    try {
      await _server.save(body, id: couponId);
      _coordinator.showMessage(AppMessageFactory.success('Cupom salvo.'));
      _coordinator.close();
    } on ApiException catch (e) {
      handleAdminError(e);
    } finally {
      _saving = false;
      notifyListeners();
    }
  }

  @override
  void onInterScreenAction(InterScreenAction action) => handleAdminInterScreenAction(action);

  // ------------------------------------------------------------- componentes

  TopBarViewModel get topBar => TopBarFactory.back(title: isNew ? 'Novo cupom' : 'Cupom ${_coupon?.code ?? ''}', onBack: _coordinator.close);

  /// "Usado 3 vezes · R$ 7,20 de desconto concedido" (US2, cenário 5).
  String? get usageLabel {
    final c = _coupon;
    if (c == null) return null;
    if (c.uses == 0) return 'Ainda não foi usado.';
    return 'Usado ${c.uses} ${c.uses == 1 ? 'vez' : 'vezes'} · ${Formatters.money(c.discountTotal)} de desconto concedido';
  }

  AppTextFieldViewModel get codeField => AppTextFieldFactory.text(
      label: 'Código', hint: 'GRANDE15', initialValue: code, errorText: _errors['code'], isEnabled: !isLocked, maxLength: 20, onChanged: setCode);

  SegmentedControlViewModel get kindControl => SegmentedControlFactory.options(
        options: const ['Percentual', 'Valor em R\$'],
        selectedIndex: kind == 'percent' ? 0 : 1,
        onChanged: isLocked ? null : (i) => selectKind(i == 0 ? 'percent' : 'fixed'),
      );

  AppTextFieldViewModel get valueField => AppTextFieldFactory.money(
      label: kind == 'percent' ? 'Desconto (%)' : 'Desconto (R\$)',
      initialValue: value,
      errorText: _errors['value'],
      isEnabled: !isLocked,
      onChanged: setValue);

  AppTextFieldViewModel get minField => AppTextFieldFactory.money(
      label: 'Valor mínimo dos produtos (R\$, opcional)',
      initialValue: minTotal,
      errorText: _errors['min'],
      isEnabled: !isLocked,
      onChanged: setMinTotal);

  AppTextFieldViewModel get startsField => AppTextFieldFactory.text(
      label: 'Início (dd/mm/aaaa)', initialValue: startsAt, errorText: _errors['startsAt'], isEnabled: !isLocked, onChanged: setStartsAt);

  AppTextFieldViewModel get endsField =>
      AppTextFieldFactory.text(label: 'Fim (dd/mm/aaaa)', initialValue: endsAt, errorText: _errors['endsAt'], onChanged: setEndsAt);

  AppTextFieldViewModel get ruleField =>
      AppTextFieldFactory.text(label: 'Regra', initialValue: rule, errorText: _errors['rule'], maxLength: 200, onChanged: setRule);

  List<SelectableChipViewModel> get optionChips => [
        SelectableChipFactory.category(
            label: 'Aparece em "Seus cupons"', isSelected: isPublic, isEnabled: !isLocked, onSelected: isLocked ? null : togglePublic),
        SelectableChipFactory.category(
            label: 'Só no primeiro pedido', isSelected: firstOrderOnly, isEnabled: !isLocked, onSelected: isLocked ? null : toggleFirstOrder),
      ];

  CompatibilityPickerViewModel get compatibility => CompatibilityPickerFactory.make(
        locked: isLocked,
        warning: hasActiveMatch ? null : noActiveProduct,
        groups: [
          CompatibilityGroup(
            title: 'Tipos',
            options: [for (final c in _categories) CompatibilityOption(id: c.id, label: c.name, isSelected: categories.contains(c.id))],
            onToggle: toggleCategory,
          ),
          CompatibilityGroup(
            title: 'Tamanhos',
            options: [
              for (final s in const ['S', 'M', 'L'])
                CompatibilityOption(id: s, label: AdminInput.size(s), isSelected: sizes.contains(s)),
            ],
            onToggle: toggleSize,
          ),
          CompatibilityGroup(
            title: 'Produtos',
            options: [
              for (final p in _products)
                if (p.status != ProductStatus.archived || products.contains(p.id))
                  CompatibilityOption(
                      id: p.id,
                      label: p.status == ProductStatus.archived ? '${p.name} (arquivado)' : p.name,
                      isSelected: products.contains(p.id)),
            ],
            onToggle: toggleProduct,
          ),
        ],
      );

  ActionButtonViewModel get saveButton =>
      ActionButtonFactory.primary(label: isNew ? 'Criar cupom' : 'Salvar', isLoading: _saving, onPressed: _saving ? null : save);
}
