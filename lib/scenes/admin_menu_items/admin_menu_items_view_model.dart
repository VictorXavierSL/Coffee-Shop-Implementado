import 'package:core/core.dart';
import 'package:design_system/design_system.dart';
import 'package:flutter/material.dart';

import '../../app/admin_scene.dart';
import '../../app/inter_screens/inter_screen_controller.dart';
import '../../app/inter_screens/inter_screen_priority.dart';
import '../../app/inter_screens/inter_screen_texts.dart';
import '../../app/safe_change_notifier.dart';
import 'admin_menu_items_coordinator.dart';
import 'admin_menu_items_server.dart';

/// Cardápio do ADM (025 US1): todos os produtos com a situação, filtro por situação, "Novo
/// produto" e os atalhos para Categorias e Adicionais. Volta do formulário → recarrega.
class AdminMenuItemsViewModel extends ChangeNotifier with SafeChangeNotifier, InterScreenController, AdminErrorHandling {
  AdminMenuItemsViewModel({required AdminMenuItemsServer server, required AdminMenuItemsCoordinator coordinator})
      : _server = server,
        _coordinator = coordinator;

  final AdminMenuItemsServer _server;
  final AdminMenuItemsCoordinator _coordinator;

  @override
  AdminSceneCoordinator get adminCoordinator => _coordinator;

  static const emptyText = 'Nenhum produto nesta situação.';

  List<AdminProduct> _products = const [];
  Map<String, String> _categories = const {};
  ProductStatus? _filter;

  ProductStatus? get filter => _filter;
  List<AdminProduct> get products =>
      [for (final p in _products) if (_filter == null || p.status == _filter) p];

  Future<void> load() async {
    final error = await runBlocking(InterScreenTexts.adminMenu, _server.load, ((List<AdminProduct>, List<AdminCategory>) r) {
      _products = r.$1;
      _categories = {for (final c in r.$2) c.id: c.name};
      notifyListeners();
    });
    if (error != null) handleAdminError(error);
  }

  void selectFilter(ProductStatus? status) {
    _filter = status;
    notifyListeners();
  }

  Future<void> open(String? productId) async {
    await _coordinator.openProduct(productId);
    await load();
  }

  Future<void> openCategories() async {
    await _coordinator.openCategories();
    await load();
  }

  Future<void> openExtras() => _coordinator.openExtras();

  @override
  void onInterScreenAction(InterScreenAction action) => handleAdminInterScreenAction(action);

  // ------------------------------------------------------------- componentes

  TopBarViewModel get topBar => TopBarFactory.back(title: 'Cardápio', onBack: _coordinator.close);

  List<SelectableChipViewModel> get filterChips => [
        SelectableChipFactory.category(label: 'Todos', isSelected: _filter == null, onSelected: () => selectFilter(null)),
        for (final s in ProductStatus.values)
          SelectableChipFactory.category(label: s.label, isSelected: _filter == s, onSelected: () => selectFilter(s)),
      ];

  ActionButtonViewModel get newButton => ActionButtonFactory.primary(label: 'Novo produto', onPressed: () => open(null));

  List<ShortcutRowViewModel> get shortcuts => [
        ShortcutRowFactory.make(
            icon: Icons.category_outlined, label: 'Categorias', trailing: '${_categories.length}', onTap: openCategories),
        ShortcutRowFactory.make(icon: Icons.add_circle_outline_rounded, label: 'Adicionais', onTap: openExtras),
      ];

  static AdminProductTileStatus _status(ProductStatus s) => switch (s) {
        ProductStatus.active => AdminProductTileStatus.active,
        ProductStatus.unavailable => AdminProductTileStatus.unavailable,
        ProductStatus.archived => AdminProductTileStatus.archived,
      };

  List<AdminProductTileViewModel> get tiles => [
        for (final p in products)
          AdminProductTileFactory.make(
            name: p.name,
            category: _categories[p.categoryId] ?? p.categoryId,
            prices: [for (final s in p.sizes) '${AdminInput.size(s.code)} ${Formatters.money(s.price)}'],
            status: _status(p.status),
            hasLoss: p.sizes.any((s) => s.loss),
            onTap: () => open(p.id),
          ),
      ];
}
