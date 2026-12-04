import 'package:core/core.dart';
import 'package:design_system/design_system.dart';
import 'package:flutter/material.dart';

import '../../app/admin_scene.dart';
import '../../app/dashboard_format.dart';
import '../../app/inter_screens/inter_screen_controller.dart';
import '../../app/inter_screens/inter_screen_priority.dart';
import '../../app/inter_screens/inter_screen_texts.dart';
import '../../app/safe_change_notifier.dart';
import 'admin_dashboard_coordinator.dart';
import 'admin_dashboard_server.dart';

/// Dashboard de lucros (027 US1): períodos Hoje, 7 dias, 30 dias e intervalo; resumo em R\$
/// calculado pelo servidor; gráfico de faturamento e lucro; mais pedidos e mais bem avaliados;
/// aviso dos produtos sem custo. Atalhos para Regiões (US2) e Status do servidor (US3).
class AdminDashboardViewModel extends ChangeNotifier with SafeChangeNotifier, InterScreenController, AdminErrorHandling {
  AdminDashboardViewModel({
    required AdminDashboardServer server,
    required AdminDashboardCoordinator coordinator,
    DashboardPeriod period = const DashboardPeriod.today(),
  })  : _server = server,
        _coordinator = coordinator,
        _period = period;

  final AdminDashboardServer _server;
  final AdminDashboardCoordinator _coordinator;

  @override
  AdminSceneCoordinator get adminCoordinator => _coordinator;

  static const emptyText = 'Nenhum pedido neste período.';

  DashboardPeriod _period;
  DashboardSummary? _summary;
  DashboardRankings? _rankings;

  DashboardPeriod get period => _period;
  DashboardSummary? get summary => _summary;
  DashboardRankings? get rankings => _rankings;
  bool get isEmpty => _summary != null && _summary!.orders == 0;

  Future<void> load() async {
    final error = await runBlocking(InterScreenTexts.adminDashboard, () => _server.load(_period),
        ((DashboardSummary, DashboardRankings) r) {
      _summary = r.$1;
      _rankings = r.$2;
      notifyListeners();
    });
    if (error != null) handleAdminError(error);
  }

  Future<void> selectPeriod(DashboardPeriodKind kind) async {
    if (kind == DashboardPeriodKind.custom) {
      final initial = _period.from != null && _period.to != null ? DateTimeRange(start: _period.from!, end: _period.to!) : null;
      final range = await _coordinator.pickRange(initial: initial);
      if (range == null) return;
      if (range.end.difference(range.start).inDays + 1 > 366) {
        _coordinator.showMessage(AppMessageFactory.error('Escolha um intervalo de até 1 ano.'));
        return;
      }
      _period = DashboardPeriod(kind, from: range.start, to: range.end);
    } else {
      if (kind == _period.kind) return;
      _period = DashboardPeriod(kind);
    }
    notifyListeners();
    await load();
  }

  @override
  void onInterScreenAction(InterScreenAction action) => handleAdminInterScreenAction(action);

  // ------------------------------------------------------------- componentes

  TopBarViewModel get topBar => TopBarFactory.back(title: 'Dashboard', onBack: _coordinator.close);

  String get periodTitle => DashboardFormat.period(_period);

  List<SelectableChipViewModel> get periodChips => [
        for (final k in DashboardPeriodKind.values)
          SelectableChipFactory.category(
            label: k == DashboardPeriodKind.custom && _period.kind == k ? periodTitle : k.label,
            isSelected: _period.kind == k,
            onSelected: () => selectPeriod(k),
          ),
      ];

  static String _money(double v) => Formatters.money(v);

  MoneySummaryCardViewModel? get summaryCard {
    final s = _summary;
    if (s == null) return null;
    return MoneySummaryCardFactory.make(
      title: periodTitle,
      rows: [
        MoneySummaryRow(label: 'Faturamento', value: _money(s.revenue)),
        MoneySummaryRow(label: 'Descontos (cupons e entrega)', value: _money(s.discounts)),
        MoneySummaryRow(label: 'Reembolsos', value: _money(s.refunds)),
        MoneySummaryRow(label: 'Taxas retidas', value: _money(s.retainedFees)),
        MoneySummaryRow(label: 'Custo', value: _money(s.cost)),
        MoneySummaryRow(label: 'Pedidos', value: '${s.orders}'),
        MoneySummaryRow(label: 'Ticket médio', value: _money(s.averageTicket)),
        MoneySummaryRow(label: 'Lucro', value: _money(s.profit), strong: true, negative: s.profit < 0),
      ],
      warning: s.missingCostProducts == 0
          ? null
          : '${DashboardFormat.count(s.missingCostProducts, 'produto', 'produtos')} sem custo: '
              'o lucro pode estar maior que o real.',
    );
  }

  /// Lucro = faturamento − reembolsos − custo; descontos e taxas retidas só explicam o número.
  static const formulaNote = 'Lucro = faturamento − reembolsos − custo. Descontos e taxas retidas aparecem para explicar o '
      'número. Pedido cancelado antes do preparo não entra no custo.';

  BarChartViewModel? get chart {
    final s = _summary;
    if (s == null) return null;
    return BarChartFactory.make(
      emptyText: emptyText,
      points: [
        for (final p in s.series)
          BarChartPoint(
            label: DashboardFormat.axis(p.at, hourly: s.hourly),
            primary: p.revenue,
            secondary: p.profit,
            primaryText: _money(p.revenue),
            secondaryText: _money(p.profit),
          ),
      ],
    );
  }

  RankingListViewModel? get mostOrdered {
    final r = _rankings;
    if (r == null) return null;
    return RankingListFactory.make(
      title: 'Mais pedidos',
      subtitle: 'Unidades vendidas no período',
      emptyText: emptyText,
      entries: [
        for (final e in r.mostOrdered) RankingEntry(title: e.name, detail: _money(e.revenue), value: '${e.units} un.'),
      ],
    );
  }

  RankingListViewModel? get bestRated {
    final r = _rankings;
    if (r == null) return null;
    return RankingListFactory.make(
      title: 'Mais bem avaliados',
      subtitle: 'Média das avaliações visíveis, com pelo menos 3',
      emptyText: 'Nenhum café com 3 avaliações ou mais.',
      entries: [
        for (final e in r.bestRated)
          RankingEntry(
            title: e.name,
            detail: DashboardFormat.count(e.count, 'avaliação', 'avaliações'),
            value: '${DashboardFormat.average(e.average)} ★',
          ),
      ],
    );
  }

  List<AdminMenuTileViewModel> get shortcuts => [
        AdminMenuTileFactory.make(
          icon: Icons.map_outlined,
          title: 'Regiões',
          subtitle: 'Bairros com mais pedidos no período',
          onTap: () => _coordinator.openRegions(_period),
        ),
        AdminMenuTileFactory.make(
          icon: Icons.monitor_heart_outlined,
          title: 'Status do servidor',
          subtitle: 'Serviços, números e erros das últimas 24 horas',
          onTap: _coordinator.openStatus,
        ),
      ];
}
