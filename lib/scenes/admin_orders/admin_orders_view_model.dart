import 'package:core/core.dart';
import 'package:design_system/design_system.dart';
import 'package:flutter/foundation.dart';

import '../../app/admin_format.dart';
import '../../app/inter_screens/error_catalog.dart';
import '../../app/inter_screens/inter_screen_controller.dart';
import '../../app/inter_screens/inter_screen_priority.dart';
import '../../app/inter_screens/inter_screen_texts.dart';
import '../../app/safe_change_notifier.dart';
import 'admin_orders_coordinator.dart';
import 'admin_orders_server.dart';

/// Pedidos do ADM (024 FR-004): filtros do dia, em aberto e todos, e por etapa; 20 por vez.
class AdminOrdersViewModel extends ChangeNotifier with SafeChangeNotifier, InterScreenController {
  AdminOrdersViewModel({
    required AdminOrdersServer server,
    required AdminOrdersCoordinator coordinator,
    AdminOrderFilter filter = AdminOrderFilter.today,
  })  : _server = server,
        _coordinator = coordinator,
        _filter = filter;

  final AdminOrdersServer _server;
  final AdminOrdersCoordinator _coordinator;

  static const filters = AdminOrderFilter.values;
  static const emptyText = 'Nenhum pedido neste filtro.';

  AdminOrderFilter _filter;
  OrderStatus? _status;
  List<AdminOrderSummary> _orders = const [];
  String? _cursor;
  bool _loadingMore = false;

  AdminOrderFilter get filter => _filter;
  OrderStatus? get status => _status;
  List<AdminOrderSummary> get orders => _orders;
  bool get hasMore => _cursor != null;
  bool get isLoadingMore => _loadingMore;

  static String filterLabel(AdminOrderFilter f) => switch (f) {
        AdminOrderFilter.today => 'Do dia',
        AdminOrderFilter.open => 'Em aberto',
        AdminOrderFilter.all => 'Todos',
      };

  Future<void> load() async {
    final error = await runBlocking(
        InterScreenTexts.adminOrders, () => _server.orders(filter: _filter, status: _status), (AdminPage<AdminOrderSummary> p) {
      _orders = p.items;
      _cursor = p.nextCursor;
      notifyListeners();
    });
    if (error != null) _fail(error);
  }

  Future<void> selectFilter(AdminOrderFilter f) async {
    if (f == _filter) return;
    _filter = f;
    notifyListeners();
    await load();
  }

  Future<void> selectStatus(OrderStatus? s) async {
    if (s == _status) return;
    _status = s;
    notifyListeners();
    await load();
  }

  Future<void> loadMore() async {
    final cursor = _cursor;
    if (cursor == null || _loadingMore) return;
    _loadingMore = true;
    notifyListeners();
    try {
      final page = await _server.orders(filter: _filter, status: _status, cursor: cursor);
      _orders = [..._orders, ...page.items];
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

  TopBarViewModel get topBar => TopBarFactory.back(title: 'Pedidos', onBack: _coordinator.close);

  SegmentedControlViewModel get filterControl => SegmentedControlFactory.options(
        options: [for (final f in filters) filterLabel(f)],
        selectedIndex: filters.indexOf(_filter),
        onChanged: (i) => selectFilter(filters[i]),
      );

  /// "Todas as etapas" e cada etapa do pedido.
  List<SelectableChipViewModel> get statusChips => [
        SelectableChipFactory.category(label: 'Todas as etapas', isSelected: _status == null, onSelected: () => selectStatus(null)),
        for (final s in OrderStatus.values)
          SelectableChipFactory.category(label: AdminFormat.status(s), isSelected: _status == s, onSelected: () => selectStatus(s)),
      ];

  List<OrderHistoryTileViewModel> get tiles => [
        for (final o in _orders)
          OrderHistoryTileFactory.make(
            number: o.number,
            dateLabel: '${AdminFormat.dateTime(o.createdAt)} · ${o.customerName}',
            itemsLabel: o.itemsSummary,
            totalLabel: Formatters.money(o.total),
            statusLabel: AdminFormat.status(o.status),
            tone: switch (o.status) {
              OrderStatus.delivered || OrderStatus.completed || OrderStatus.pickedUp => OrderStatusTone.ok,
              OrderStatus.cancelled || OrderStatus.notPaid => OrderStatusTone.bad,
              _ => OrderStatusTone.neutral,
            },
            onTap: () => _coordinator.openOrder(o.id),
          ),
      ];

  ActionButtonViewModel get moreButton =>
      ActionButtonFactory.outline(label: _loadingMore ? 'Carregando...' : 'Ver mais', onPressed: _loadingMore ? null : loadMore);
}
