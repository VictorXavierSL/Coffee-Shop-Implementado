import 'package:core/core.dart';
import 'package:design_system/design_system.dart';
import 'package:flutter/foundation.dart';

import '../../app/admin_format.dart';
import '../../app/inter_screens/error_catalog.dart';
import '../../app/inter_screens/inter_screen_controller.dart';
import '../../app/inter_screens/inter_screen_priority.dart';
import '../../app/inter_screens/inter_screen_texts.dart';
import '../../app/safe_change_notifier.dart';
import 'admin_audit_coordinator.dart';
import 'admin_audit_server.dart';

/// Período do filtro do registro.
enum AuditPeriod {
  today('Hoje', Duration(days: 1)),
  week('7 dias', Duration(days: 7)),
  month('30 dias', Duration(days: 30)),
  all('Tudo', null);

  const AuditPeriod(this.label, this.span);
  final String label;
  final Duration? span;
}

/// Registro de ações (024 US3): filtros por período, ADM e tipo; mais novo primeiro, 20 por vez.
/// O antes e o depois aparecem sempre como texto simples.
class AdminAuditViewModel extends ChangeNotifier with SafeChangeNotifier, InterScreenController {
  AdminAuditViewModel({
    required AdminAuditServer server,
    required AdminAuditCoordinator coordinator,
    DateTime Function()? now,
  })  : _server = server,
        _coordinator = coordinator,
        _now = now ?? DateTime.now;

  final AdminAuditServer _server;
  final AdminAuditCoordinator _coordinator;
  final DateTime Function() _now;

  static const emptyText = 'Nenhuma ação neste filtro.';

  AuditPeriod _period = AuditPeriod.week;
  bool _onlyMine = false;
  String? _type;
  List<AuditEntry> _entries = const [];
  String? _cursor;
  bool _loadingMore = false;

  AuditPeriod get period => _period;
  bool get onlyMine => _onlyMine;
  String? get type => _type;
  List<AuditEntry> get entries => _entries;
  bool get hasMore => _cursor != null;

  /// "Hoje" começa à meia-noite do aparelho; os outros contam para trás a partir de agora.
  DateTime? get _from {
    final span = _period.span;
    if (span == null) return null;
    final now = _now();
    if (_period == AuditPeriod.today) return DateTime(now.year, now.month, now.day);
    return now.subtract(span);
  }

  Future<AdminPage<AuditEntry>> _fetch(String? cursor) =>
      _server.audit(from: _from, adminId: _onlyMine ? _server.myId : null, type: _type, cursor: cursor);

  Future<void> load() async {
    final error = await runBlocking(InterScreenTexts.adminAudit, () => _fetch(null), (AdminPage<AuditEntry> p) {
      _entries = p.items;
      _cursor = p.nextCursor;
      notifyListeners();
    });
    if (error != null) _fail(error);
  }

  Future<void> selectPeriod(AuditPeriod p) async {
    if (p == _period) return;
    _period = p;
    await load();
  }

  Future<void> toggleOnlyMine() async {
    _onlyMine = !_onlyMine;
    await load();
  }

  Future<void> selectType(String? t) async {
    if (t == _type) return;
    _type = t;
    await load();
  }

  Future<void> loadMore() async {
    final cursor = _cursor;
    if (cursor == null || _loadingMore) return;
    _loadingMore = true;
    notifyListeners();
    try {
      final page = await _fetch(cursor);
      _entries = [..._entries, ...page.items];
      _cursor = page.nextCursor;
    } on ApiException catch (e) {
      _fail(e);
    } finally {
      _loadingMore = false;
      notifyListeners();
    }
  }

  void _fail(ApiException e) {
    if (e.code == 'forbidden') {
      _coordinator.accessDenied();
    } else if (e.statusCode == 401) {
      _coordinator.sessionExpired();
    } else {
      _coordinator.showMessage(AppMessageFactory.error(ErrorCatalog.resolve(e).title));
    }
  }

  @override
  void onInterScreenAction(InterScreenAction action) {
    switch (action) {
      case InterScreenAction.goLogin:
        _coordinator.sessionExpired();
      case InterScreenAction.goHome || InterScreenAction.goMenu:
        _coordinator.close();
      case _:
        break;
    }
  }

  // ------------------------------------------------------------- componentes

  TopBarViewModel get topBar => TopBarFactory.back(title: 'Registro de ações', onBack: _coordinator.close);

  SegmentedControlViewModel get periodControl => SegmentedControlFactory.options(
        options: [for (final p in AuditPeriod.values) p.label],
        selectedIndex: _period.index,
        onChanged: (i) => selectPeriod(AuditPeriod.values[i]),
      );

  SelectableChipViewModel get onlyMineChip =>
      SelectableChipFactory.category(label: 'Só as minhas', isSelected: _onlyMine, onSelected: toggleOnlyMine);

  List<SelectableChipViewModel> get typeChips => [
        SelectableChipFactory.category(label: 'Todos os tipos', isSelected: _type == null, onSelected: () => selectType(null)),
        for (final t in auditTypes)
          SelectableChipFactory.category(label: AdminFormat.auditType(t), isSelected: _type == t, onSelected: () => selectType(t)),
      ];

  static String _target(AuditEntry e) {
    final id = e.targetId;
    return switch (e.targetType) {
      'order' when id != null => 'Pedido ${AdminFormat.orderNumber(id)}',
      'system' => 'Sistema',
      _ => id == null ? e.targetType : '${e.targetType} $id',
    };
  }

  List<AuditEntryTileViewModel> get tiles => [
        for (final e in _entries)
          AuditEntryTileFactory.make(
            actionLabel: AdminFormat.action(e.action),
            adminUsername: e.adminUsername,
            dateLabel: AdminFormat.dateTime(e.createdAt),
            targetLabel: _target(e),
            before: e.before,
            after: e.after,
          ),
      ];

  ActionButtonViewModel get moreButton =>
      ActionButtonFactory.outline(label: _loadingMore ? 'Carregando...' : 'Ver mais', onPressed: _loadingMore ? null : loadMore);
}
