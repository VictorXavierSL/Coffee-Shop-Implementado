import 'package:core/core.dart';
import 'package:design_system/design_system.dart';
import 'package:flutter/foundation.dart';

import '../../app/admin_scene.dart';
import '../../app/inter_screens/inter_screen_controller.dart';
import '../../app/inter_screens/inter_screen_priority.dart';
import '../../app/inter_screens/inter_screen_texts.dart';
import '../../app/safe_change_notifier.dart';
import '../register/register_server.dart' show PickedPhoto;
import 'admin_product_form_coordinator.dart';
import 'admin_product_form_server.dart';

/// Um tamanho no formulário: vendido ou não, preço, custo e ml, em texto como foi digitado.
class SizeDraft {
  SizeDraft({required this.code, this.included = false, this.price = '', this.cost = '', this.ml = ''});
  final String code;
  bool included;
  String price;
  String cost;
  String ml;
}

/// Formulário do produto (025 US1, FR-001 a FR-003): nome, subtítulo, descrição, categoria,
/// situação, tamanhos P/M/G com ml, preço e custo (custo acima do preço é permitido, com o
/// aviso), adicionais aceitos e foto. Produto vendido não se exclui, só se arquiva. Mudanças valem
/// para carrinhos e pedidos novos; os pedidos pagos guardam os valores da compra (servidor).
class AdminProductFormViewModel extends ChangeNotifier with SafeChangeNotifier, InterScreenController, AdminErrorHandling {
  AdminProductFormViewModel({
    required this.productId,
    required AdminProductFormServer server,
    required AdminProductFormCoordinator coordinator,
  })  : _server = server,
        _coordinator = coordinator;

  String? productId;
  final AdminProductFormServer _server;
  final AdminProductFormCoordinator _coordinator;

  @override
  AdminSceneCoordinator get adminCoordinator => _coordinator;

  static const defaultMl = {'S': '150', 'M': '250', 'L': '350'};

  bool _ready = false;
  bool _saving = false;
  AdminProduct? _product;
  List<AdminCategory> _categories = const [];
  List<AdminExtra> _extras = const [];
  List<Bean> _beans = const [];

  String name = '';
  String subtitle = '';
  String description = '';
  String? categoryId;
  ProductStatus status = ProductStatus.active;
  final sizes = {for (final c in const ['S', 'M', 'L']) c: SizeDraft(code: c, ml: defaultMl[c]!)};
  final Set<String> extras = {};

  /// Grão, índices de sabor (0 a 5, em meios pontos) e leite (025 FR-002).
  String? beanId;
  bool hasMilk = false;
  bool hasProfile = false;
  final profile = {for (final k in profileKeys) k: ''};
  static const profileKeys = ['bitterness', 'sweetness', 'acidity', 'body'];
  static const profileLabels = {'bitterness': 'Amargor', 'sweetness': 'Doçura', 'acidity': 'Acidez', 'body': 'Corpo'};
  PickedPhoto? _pendingPhoto;
  String? _imageUrl;
  Map<String, String> _errors = const {};

  bool get isReady => _ready;
  bool get isNew => productId == null;
  bool get isSaving => _saving;
  bool get isSold => _product?.sold ?? false;
  String? get imageUrl => _imageUrl;
  bool get hasPendingPhoto => _pendingPhoto != null;
  Map<String, String> get errors => _errors;

  Future<void> load() async {
    final error = await runBlocking(InterScreenTexts.adminMenu, () => _server.load(productId),
        ((AdminProduct?, List<AdminCategory>, List<AdminExtra>, List<Bean>) r) {
      _categories = r.$2;
      _extras = r.$3;
      _beans = r.$4;
      final p = r.$1;
      if (p != null) _fill(p);
      categoryId ??= _categories.isEmpty ? null : _categories.first.id;
      _ready = true;
      notifyListeners();
    });
    if (error != null) handleAdminError(error);
  }

  void _fill(AdminProduct p) {
    _product = p;
    name = p.name;
    subtitle = p.subtitle;
    description = p.description;
    categoryId = p.categoryId;
    status = p.status;
    _imageUrl = p.imageUrl;
    for (final d in sizes.values) {
      d.included = false;
    }
    for (final s in p.sizes) {
      final d = sizes[s.code];
      if (d == null) continue;
      d
        ..included = true
        ..price = AdminInput.text(s.price)
        ..cost = AdminInput.text(s.cost)
        ..ml = s.ml == null ? defaultMl[s.code]! : '${s.ml}';
    }
    extras
      ..clear()
      ..addAll(p.extras);
    beanId = p.beanId;
    hasMilk = p.hasMilk;
    final s = p.profile;
    hasProfile = s != null;
    if (s != null) {
      final values = {'bitterness': s.bitterness, 'sweetness': s.sweetness, 'acidity': s.acidity, 'body': s.body};
      for (final k in profileKeys) {
        profile[k] = values[k] == null ? '' : AdminInput.text(values[k]!, decimals: 1);
      }
    }
  }

  void setName(String v) => name = v;
  void setSubtitle(String v) => subtitle = v;
  void setDescription(String v) => description = v;

  void selectCategory(String id) {
    categoryId = id;
    notifyListeners();
  }

  void selectStatus(ProductStatus s) {
    status = s;
    notifyListeners();
  }

  void toggleSize(String code, bool included) {
    sizes[code]!.included = included;
    notifyListeners();
  }

  void setSizePrice(String code, String v) {
    sizes[code]!.price = v;
    notifyListeners();
  }

  void setSizeCost(String code, String v) {
    sizes[code]!.cost = v;
    notifyListeners();
  }

  void setSizeMl(String code, String v) => sizes[code]!.ml = v;

  /// Tocar no grão escolhido tira a escolha (sem grão).
  void selectBean(String id) {
    beanId = beanId == id ? null : id;
    notifyListeners();
  }

  void toggleMilk() {
    hasMilk = !hasMilk;
    notifyListeners();
  }

  void toggleProfile() {
    hasProfile = !hasProfile;
    notifyListeners();
  }

  void setProfile(String key, String v) => profile[key] = v;

  /// 0 a 5, em meios pontos ("3,5"); inválido → `null`.
  static double? profileValue(String text) {
    final v = AdminInput.number(text);
    return v == null || v < 0 || v > 5 || (v * 2) % 1 != 0 ? null : v;
  }

  void toggleExtra(String id) {
    if (!extras.remove(id)) extras.add(id);
    notifyListeners();
  }

  /// Conferência no aparelho antes de enviar (o servidor confere de novo).
  Map<String, String> validate() {
    final e = <String, String>{};
    if (name.trim().isEmpty) e['name'] = 'Informe o nome.';
    if (name.trim().length > 60) e['name'] = 'Até 60 caracteres.';
    if (categoryId == null) e['category'] = 'Escolha a categoria.';
    final included = sizes.values.where((s) => s.included).toList();
    if (included.isEmpty) e['sizes'] = 'Venda ao menos um tamanho.';
    for (final s in included) {
      final price = AdminInput.number(s.price);
      final cost = AdminInput.number(s.cost);
      if (price == null || price <= 0) e['price_${s.code}'] = 'Preço maior que zero.';
      if (cost == null || cost <= 0) e['cost_${s.code}'] = 'Custo maior que zero.';
      final ml = int.tryParse(s.ml.trim());
      if (ml == null || ml <= 0) e['ml_${s.code}'] = 'ml inválido.';
    }
    if (hasProfile) {
      for (final k in profileKeys) {
        if (profileValue(profile[k]!) == null) e['profile_$k'] = 'De 0 a 5, em meios pontos.';
      }
    }
    return e;
  }

  Json get body => {
        'name': name.trim(),
        'subtitle': subtitle.trim(),
        'description': description.trim(),
        'categoryId': categoryId,
        'status': status.apiValue,
        'sizes': [
          for (final s in sizes.values)
            if (s.included)
              {
                'code': s.code,
                'price': AdminInput.number(s.price),
                'cost': AdminInput.number(s.cost),
                'ml': int.tryParse(s.ml.trim()),
              },
        ],
        'extras': [for (final e in _extras) if (extras.contains(e.id)) e.id],
        'beanId': beanId,
        'profile': hasProfile ? {for (final k in profileKeys) k: profileValue(profile[k]!)} : null,
        'hasMilk': hasMilk,
      };

  Future<void> save() async {
    _errors = validate();
    if (_errors.isNotEmpty) {
      notifyListeners();
      _coordinator.showMessage(AppMessageFactory.error('Confira os campos marcados.'));
      return;
    }
    _saving = true;
    notifyListeners();
    try {
      final id = productId;
      final saved = id == null ? await _server.create(body) : await _server.update(id, body);
      productId = saved.id;
      _fill(saved);
      final photo = _pendingPhoto;
      if (photo != null) {
        _imageUrl = await _server.uploadImage(saved.id, photo);
        _pendingPhoto = null;
      }
      _coordinator.showMessage(AppMessageFactory.success(id == null ? 'Produto criado.' : 'Produto salvo.'));
      _coordinator.close();
    } on ApiException catch (e) {
      handleAdminError(e);
    } finally {
      _saving = false;
      notifyListeners();
    }
  }

  /// Foto: em produto já salvo, envia na hora; em produto novo, guarda até salvar.
  Future<void> pickPhoto() async {
    final photo = await _server.pickPhoto();
    if (photo == null) return;
    final id = productId;
    if (id == null) {
      _pendingPhoto = photo;
      notifyListeners();
      return;
    }
    try {
      _imageUrl = await _server.uploadImage(id, photo);
      _coordinator.showMessage(AppMessageFactory.success('Foto atualizada.'));
    } on ApiException catch (e) {
      handleAdminError(e);
    }
    notifyListeners();
  }

  /// Produto vendido → arquivar (some do catálogo, pedidos antigos intactos). Nunca vendido →
  /// excluir de vez.
  Future<void> removeOrArchive() async {
    final id = productId;
    if (id == null) return;
    if (isSold) {
      final ok = await _coordinator.confirm(
          title: 'Arquivar produto?',
          message: 'Ele sai do catálogo, mas os pedidos antigos continuam com ele.',
          confirmLabel: 'Arquivar');
      if (!ok) return;
      status = ProductStatus.archived;
      await save();
      return;
    }
    final ok = await _coordinator.confirm(
        title: 'Excluir produto?', message: 'Ele nunca foi vendido e será apagado.', confirmLabel: 'Excluir');
    if (!ok) return;
    try {
      await _server.delete(id);
      _coordinator.showMessage(AppMessageFactory.success('Produto excluído.'));
      _coordinator.close();
    } on ApiException catch (e) {
      handleAdminError(e);
    }
  }

  @override
  void onInterScreenAction(InterScreenAction action) => handleAdminInterScreenAction(action);

  // ------------------------------------------------------------- componentes

  TopBarViewModel get topBar => TopBarFactory.back(title: isNew ? 'Novo produto' : 'Editar produto', onBack: _coordinator.close);

  AppTextFieldViewModel get nameField => AppTextFieldFactory.text(
      label: 'Nome', initialValue: name, errorText: _errors['name'], maxLength: 60, onChanged: setName);
  AppTextFieldViewModel get subtitleField =>
      AppTextFieldFactory.text(label: 'Subtítulo', initialValue: subtitle, maxLength: 80, onChanged: setSubtitle);
  AppTextFieldViewModel get descriptionField =>
      AppTextFieldFactory.text(label: 'Descrição', initialValue: description, maxLength: 600, onChanged: setDescription);

  String? get categoryError => _errors['category'];
  String? get sizesError => _errors['sizes'];

  List<SelectableChipViewModel> get categoryChips => [
        for (final c in _categories)
          SelectableChipFactory.category(label: c.name, isSelected: categoryId == c.id, onSelected: () => selectCategory(c.id)),
      ];

  SegmentedControlViewModel get statusControl => SegmentedControlFactory.options(
        options: [for (final s in ProductStatus.values) s.label],
        selectedIndex: ProductStatus.values.indexOf(status),
        onChanged: (i) => selectStatus(ProductStatus.values[i]),
      );

  List<PriceCostRowViewModel> get sizeRows => [
        for (final s in sizes.values)
          PriceCostRowFactory.make(
            title: AdminInput.size(s.code),
            price: s.price,
            cost: s.cost,
            priceError: _errors['price_${s.code}'],
            costError: _errors['cost_${s.code}'],
            onPriceChanged: (v) => setSizePrice(s.code, v),
            onCostChanged: (v) => setSizeCost(s.code, v),
            included: s.included,
            onIncludedChanged: (v) => toggleSize(s.code, v),
            extraField: AppTextFieldFactory.number(
                label: 'ml', initialValue: s.ml, errorText: _errors['ml_${s.code}'], isEnabled: s.included, onChanged: (v) => setSizeMl(s.code, v)),
          ),
      ];

  List<SelectableChipViewModel> get extraChips => [
        for (final e in _extras)
          SelectableChipFactory.category(
              label: e.isAvailable ? e.name : '${e.name} (indisponível)',
              isSelected: extras.contains(e.id),
              onSelected: () => toggleExtra(e.id)),
      ];

  List<SelectableChipViewModel> get beanChips => [
        for (final b in _beans)
          SelectableChipFactory.category(label: b.name, isSelected: beanId == b.id, onSelected: () => selectBean(b.id)),
      ];

  List<SelectableChipViewModel> get tasteChips => [
        SelectableChipFactory.category(label: 'Aceita leite', isSelected: hasMilk, onSelected: toggleMilk),
        SelectableChipFactory.category(label: 'Tem índices de sabor', isSelected: hasProfile, onSelected: toggleProfile),
      ];

  List<AppTextFieldViewModel> get profileFields => [
        if (hasProfile)
          for (final k in profileKeys)
            AppTextFieldFactory.money(
                label: profileLabels[k]!, hint: '0 a 5', initialValue: profile[k]!, errorText: _errors['profile_$k'], onChanged: (v) => setProfile(k, v)),
      ];

  String get photoLabel => hasPendingPhoto
      ? 'Foto escolhida: vai junto ao salvar.'
      : (_imageUrl == null ? 'Sem foto: o catálogo usa o desenho do café.' : 'Foto enviada.');

  ActionButtonViewModel get photoButton => ActionButtonFactory.outline(label: 'Escolher foto', onPressed: pickPhoto);

  ActionButtonViewModel get saveButton =>
      ActionButtonFactory.primary(label: isNew ? 'Criar produto' : 'Salvar', isLoading: _saving, onPressed: _saving ? null : save);

  ActionButtonViewModel? get removeButton => isNew
      ? null
      : ActionButtonFactory.outline(label: isSold ? 'Arquivar' : 'Excluir', onPressed: _saving ? null : removeOrArchive);
}
