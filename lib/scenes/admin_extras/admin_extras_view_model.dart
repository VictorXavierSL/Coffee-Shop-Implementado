import 'package:core/core.dart';
import 'package:design_system/design_system.dart';
import 'package:flutter/foundation.dart';

import '../../app/admin_scene.dart';
import '../../app/inter_screens/inter_screen_controller.dart';
import '../../app/inter_screens/inter_screen_priority.dart';
import '../../app/inter_screens/inter_screen_texts.dart';
import '../../app/safe_change_notifier.dart';
import 'admin_extras_coordinator.dart';
import 'admin_extras_server.dart';

/// Uma linha da lista de adicionais.
@immutable
class ExtraRow {
  const ExtraRow({required this.title, required this.detail, required this.available, this.lossWarning, required this.onTap, required this.onAvailable});
  final String title;
  final String detail;
  final bool available;
  final String? lossWarning;
  final VoidCallback onTap;
  final ValueChanged<bool> onAvailable;
}

/// Adicionais da 023 com preço, custo, limite e disponibilidade (025 US1, cenário 5). Indisponível
/// some dos detalhes do cliente e sai dos carrinhos com o aviso da 023 (servidor).
class AdminExtrasViewModel extends ChangeNotifier with SafeChangeNotifier, InterScreenController, AdminErrorHandling {
  AdminExtrasViewModel({required AdminExtrasServer server, required AdminExtrasCoordinator coordinator})
      : _server = server,
        _coordinator = coordinator;

  final AdminExtrasServer _server;
  final AdminExtrasCoordinator _coordinator;

  @override
  AdminSceneCoordinator get adminCoordinator => _coordinator;

  List<AdminExtra> _extras = const [];
  List<AdminExtra> get extras => _extras;

  Future<void> load() async {
    final error = await runBlocking(InterScreenTexts.adminMenu, _server.extras, (List<AdminExtra> list) {
      _extras = list;
      notifyListeners();
    });
    if (error != null) handleAdminError(error);
  }

  /// [extra] nulo = novo.
  Future<void> edit(AdminExtra? extra) async {
    final values = await _coordinator.editFields(
      title: extra == null ? 'Novo adicional' : 'Editar adicional',
      fields: [
        AdminField(key: 'name', label: 'Nome', initial: extra?.name ?? '', maxLength: 40),
        AdminField(key: 'price', label: 'Preço (R\$)', initial: extra == null ? '' : AdminInput.text(extra.price), money: true),
        AdminField(key: 'cost', label: 'Custo (R\$)', initial: extra == null ? '' : AdminInput.text(extra.cost), money: true),
        AdminField(key: 'max', label: 'Limite por bebida (1 a 5)', initial: '${extra?.maxQuantity ?? 1}', money: true),
      ],
    );
    if (values == null) return;
    final price = AdminInput.number(values['price']!);
    final cost = AdminInput.number(values['cost']!);
    final max = int.tryParse(values['max']!.trim());
    if (price == null || price <= 0 || cost == null || cost <= 0 || max == null || max < 1 || max > 5) {
      _coordinator.showMessage(AppMessageFactory.error('Preço e custo maiores que zero; limite de 1 a 5.'));
      return;
    }
    await _save({'name': values['name']!.trim(), 'price': price, 'cost': cost, 'maxQuantity': max, if (extra == null) 'isAvailable': true},
        id: extra?.id);
  }

  Future<void> setAvailable(AdminExtra extra, bool available) => _save({'isAvailable': available}, id: extra.id);

  Future<void> _save(Json body, {String? id}) async {
    try {
      final saved = await _server.save(body, id: id);
      if (saved.loss) _coordinator.showMessage(AppMessageFactory.info('Adicional salvo. Ele dá prejuízo: o custo passa do preço.'));
      await load();
    } on ApiException catch (e) {
      handleAdminError(e);
    }
  }

  @override
  void onInterScreenAction(InterScreenAction action) => handleAdminInterScreenAction(action);

  TopBarViewModel get topBar => TopBarFactory.back(title: 'Adicionais', onBack: _coordinator.close);

  ActionButtonViewModel get newButton => ActionButtonFactory.primary(label: 'Novo adicional', onPressed: () => edit(null));

  List<ExtraRow> get rows => [
        for (final e in _extras)
          ExtraRow(
            title: e.name,
            detail: '${Formatters.money(e.price)} · custo ${Formatters.money(e.cost)} · até ${e.maxQuantity}',
            available: e.isAvailable,
            lossWarning: e.loss ? 'Este adicional dá prejuízo.' : null,
            onTap: () => edit(e),
            onAvailable: (v) => setAvailable(e, v),
          ),
      ];
}
