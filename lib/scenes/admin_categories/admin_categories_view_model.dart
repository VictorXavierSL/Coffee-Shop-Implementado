import 'package:core/core.dart';
import 'package:design_system/design_system.dart';
import 'package:flutter/material.dart';

import '../../app/admin_scene.dart';
import '../../app/inter_screens/inter_screen_controller.dart';
import '../../app/inter_screens/inter_screen_priority.dart';
import '../../app/inter_screens/inter_screen_texts.dart';
import '../../app/safe_change_notifier.dart';
import 'admin_categories_coordinator.dart';
import 'admin_categories_server.dart';

/// Categorias (tipos) do cardápio (025 FR-002): criar e renomear (1 a 30 caracteres, sem repetir).
class AdminCategoriesViewModel extends ChangeNotifier with SafeChangeNotifier, InterScreenController, AdminErrorHandling {
  AdminCategoriesViewModel({required AdminCategoriesServer server, required AdminCategoriesCoordinator coordinator})
      : _server = server,
        _coordinator = coordinator;

  final AdminCategoriesServer _server;
  final AdminCategoriesCoordinator _coordinator;

  @override
  AdminSceneCoordinator get adminCoordinator => _coordinator;

  List<AdminCategory> _categories = const [];
  List<AdminCategory> get categories => _categories;

  Future<void> load() async {
    final error = await runBlocking(InterScreenTexts.adminMenu, _server.categories, (List<AdminCategory> list) {
      _categories = list;
      notifyListeners();
    });
    if (error != null) handleAdminError(error);
  }

  /// [category] nulo = nova.
  Future<void> edit(AdminCategory? category) async {
    final values = await _coordinator.editFields(
      title: category == null ? 'Nova categoria' : 'Renomear categoria',
      fields: [AdminField(key: 'name', label: 'Nome', initial: category?.name ?? '', maxLength: 30)],
    );
    final name = values?['name'];
    if (name == null) return;
    try {
      await _server.save(name, id: category?.id);
      _coordinator.showMessage(AppMessageFactory.success('Categoria salva.'));
      await load();
    } on ApiException catch (e) {
      handleAdminError(e);
    }
  }

  @override
  void onInterScreenAction(InterScreenAction action) => handleAdminInterScreenAction(action);

  TopBarViewModel get topBar => TopBarFactory.back(title: 'Categorias', onBack: _coordinator.close);

  ActionButtonViewModel get newButton => ActionButtonFactory.primary(label: 'Nova categoria', onPressed: () => edit(null));

  List<ShortcutRowViewModel> get rows => [
        for (final c in _categories)
          ShortcutRowFactory.make(
            icon: Icons.category_outlined,
            label: c.name,
            trailing: c.products == 1 ? '1 produto' : '${c.products} produtos',
            onTap: () => edit(c),
          ),
      ];
}
