import 'dart:async';

import 'package:core/core.dart';
import 'package:design_system/design_system.dart';
import 'package:flutter/foundation.dart';

import '../../app/admin_scene.dart';
import '../../app/inter_screens/inter_screen_controller.dart';
import '../../app/inter_screens/inter_screen_priority.dart';
import '../../app/inter_screens/inter_screen_texts.dart';
import '../../app/safe_change_notifier.dart';
import 'admin_users_coordinator.dart';
import 'admin_users_server.dart';

/// Filtro da lista (026 FR-001, FR-005a).
enum UserFilter {
  all('Todas'),
  active('Ativas'),
  suspended('Suspensas'),
  underReview('Em análise'),
  locked('Bloqueadas por tentativas'),
  admins('ADM');

  const UserFilter(this.label);
  final String label;
}

/// Usuários (026 US1) ou Entregadores (US6, [couriers]): busca por nome, usuário ou e-mail
/// (o servidor trata curingas como texto), filtros, 20 por vez. Volta da ficha → recarrega.
class AdminUsersViewModel extends ChangeNotifier with SafeChangeNotifier, InterScreenController, AdminErrorHandling {
  AdminUsersViewModel({
    required this.couriers,
    required AdminUsersServer server,
    required AdminUsersCoordinator coordinator,
    this.debounce = const Duration(milliseconds: 350),
  })  : _server = server,
        _coordinator = coordinator;

  final bool couriers;
  final AdminUsersServer _server;
  final AdminUsersCoordinator _coordinator;
  final Duration debounce;

  @override
  AdminSceneCoordinator get adminCoordinator => _coordinator;

  String get emptyText => couriers ? 'Nenhum entregador neste filtro.' : 'Nenhuma conta neste filtro.';

  String _query = '';
  UserFilter _filter = UserFilter.all;
  List<AdminUserRow> _rows = const [];
  String? _cursor;
  bool _loadingMore = false;
  Timer? _timer;

  UserFilter get filter => _filter;
  List<AdminUserRow> get rows => _rows;
  bool get hasMore => _cursor != null;

  Future<AdminUserPage> _fetch(String? cursor) => _server.page(
        couriers: couriers,
        q: _query,
        status: switch (_filter) {
          UserFilter.active => AccountStatus.active,
          UserFilter.suspended => AccountStatus.suspended,
          UserFilter.underReview => AccountStatus.underReview,
          _ => null,
        },
        locked: _filter == UserFilter.locked,
        role: _filter == UserFilter.admins ? AdminRole.admin : null,
        cursor: cursor,
      );

  Future<void> load() async {
    final error = await runBlocking(InterScreenTexts.adminUsers, () => _fetch(null), (AdminUserPage p) {
      _rows = p.items;
      _cursor = p.nextCursor;
      notifyListeners();
    });
    if (error != null) handleAdminError(error);
  }

  /// Busca com espera curta, para não consultar a cada tecla.
  void search(String text) {
    _query = text;
    _timer?.cancel();
    _timer = Timer(debounce, load);
  }

  Future<void> selectFilter(UserFilter f) async {
    if (f == _filter) return;
    _filter = f;
    await load();
  }

  Future<void> loadMore() async {
    final cursor = _cursor;
    if (cursor == null || _loadingMore) return;
    _loadingMore = true;
    notifyListeners();
    try {
      final p = await _fetch(cursor);
      _rows = [..._rows, ...p.items];
      _cursor = p.nextCursor;
    } on ApiException catch (e) {
      handleAdminError(e);
    } finally {
      _loadingMore = false;
      notifyListeners();
    }
  }

  Future<void> open(String id) async {
    await _coordinator.openUser(id, courier: couriers);
    await load();
  }

  @override
  void onInterScreenAction(InterScreenAction action) => handleAdminInterScreenAction(action);

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  // ------------------------------------------------------------- componentes

  TopBarViewModel get topBar => TopBarFactory.back(title: couriers ? 'Entregadores' : 'Usuários', onBack: _coordinator.close);

  AppTextFieldViewModel get searchField =>
      AppTextFieldFactory.text(label: 'Buscar', hint: 'Nome, usuário ou e-mail', initialValue: _query, maxLength: 80, onChanged: search);

  List<SelectableChipViewModel> get filterChips => [
        for (final f in UserFilter.values)
          if (!couriers || f != UserFilter.admins)
            SelectableChipFactory.category(label: f.label, isSelected: _filter == f, onSelected: () => selectFilter(f)),
      ];

  List<UserRowTileViewModel> get tiles => [
        for (final u in _rows)
          UserRowTileFactory.make(
            name: u.name,
            username: u.username,
            email: u.email,
            status: u.status.apiValue,
            role: u.role.apiValue,
            locked: u.locked,
            onTap: () => open(u.id),
          ),
      ];

  ActionButtonViewModel get moreButton =>
      ActionButtonFactory.outline(label: _loadingMore ? 'Carregando...' : 'Ver mais', onPressed: _loadingMore ? null : loadMore);
}
