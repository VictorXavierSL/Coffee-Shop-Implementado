import 'package:core/core.dart';
import 'package:design_system/design_system.dart';
import 'package:flutter/foundation.dart';

import '../../app/admin_scene.dart';
import '../../app/dashboard_format.dart';
import '../../app/inter_screens/inter_screen_controller.dart';
import '../../app/inter_screens/inter_screen_priority.dart';
import '../../app/inter_screens/inter_screen_texts.dart';
import '../../app/safe_change_notifier.dart';
import 'admin_regions_coordinator.dart';
import 'admin_regions_server.dart';

/// Um círculo do mapa: centro do bairro e a intensidade (0 a 1) pelo número de pedidos.
typedef RegionCircle = ({String name, double lat, double lng, double intensity, String label});

/// Onde estão os clientes que mais pedem (027 US2): bairros por pedidos de entrega, com clientes
/// diferentes e faturamento; "Retirada na loja" à parte; "Ver no mapa" com um círculo por bairro,
/// no centro do bairro (nunca o endereço de um pedido, FR-004).
class AdminRegionsViewModel extends ChangeNotifier with SafeChangeNotifier, InterScreenController, AdminErrorHandling {
  AdminRegionsViewModel({
    required AdminRegionsServer server,
    required AdminRegionsCoordinator coordinator,
    required this.period,
  })  : _server = server,
        _coordinator = coordinator;

  final AdminRegionsServer _server;
  final AdminRegionsCoordinator _coordinator;
  final DashboardPeriod period;

  @override
  AdminSceneCoordinator get adminCoordinator => _coordinator;

  static const emptyText = 'Nenhum pedido de entrega neste período.';
  static const mapUnavailable = 'Mapa indisponível agora. A lista acima mostra todos os bairros.';

  DashboardRegions? _regions;
  bool _showMap = false;

  DashboardRegions? get regions => _regions;
  bool get showMap => _showMap;

  Future<void> load() async {
    final error = await runBlocking(InterScreenTexts.adminRegions, () => _server.regions(period), (DashboardRegions r) {
      _regions = r;
      notifyListeners();
    });
    if (error != null) handleAdminError(error);
  }

  void toggleMap() {
    _showMap = !_showMap;
    notifyListeners();
  }

  @override
  void onInterScreenAction(InterScreenAction action) => handleAdminInterScreenAction(action);

  // ------------------------------------------------------------- componentes

  TopBarViewModel get topBar => TopBarFactory.back(title: 'Regiões', onBack: _coordinator.close);

  String get periodTitle => DashboardFormat.period(period);

  static String _detail(DistrictStats d) =>
      '${DashboardFormat.count(d.customers, 'cliente', 'clientes')} · ${Formatters.money(d.revenue)}';

  RankingListViewModel? get districtList {
    final r = _regions;
    if (r == null) return null;
    return RankingListFactory.make(
      title: 'Bairros com mais pedidos de entrega',
      subtitle: periodTitle,
      emptyText: emptyText,
      entries: [
        for (final d in r.districts)
          RankingEntry(title: d.name, detail: _detail(d), value: DashboardFormat.count(d.orders, 'pedido', 'pedidos')),
      ],
    );
  }

  /// "Retirada na loja", numa linha separada.
  String? get pickUpLine {
    final p = _regions?.pickUp;
    if (p == null) return null;
    return 'Retirada na loja: ${DashboardFormat.count(p.orders, 'pedido', 'pedidos')} · ${_detail(p)}';
  }

  bool get canShowMap => _regions != null && _regions!.districts.any((d) => d.hasCenter);

  /// O mapa com imagens só existe quando o servidor manda o modelo das imagens (008).
  String? get tileUrl => _regions?.tileUrl;
  String get attribution => _regions?.attribution ?? '© colaboradores do OpenStreetMap';

  ActionButtonViewModel get mapButton =>
      ActionButtonFactory.outline(label: _showMap ? 'Esconder o mapa' : 'Ver no mapa', onPressed: toggleMap);

  /// Mais escuro = mais pedidos.
  List<RegionCircle> get circles {
    final list = [for (final d in _regions?.districts ?? const <DistrictStats>[]) if (d.hasCenter) d];
    if (list.isEmpty) return const [];
    final max = list.map((d) => d.orders).reduce((a, b) => a > b ? a : b);
    return [
      for (final d in list)
        (
          name: d.name,
          lat: d.lat!,
          lng: d.lng!,
          intensity: 0.25 + 0.65 * d.orders / max,
          label: '${d.name}: ${DashboardFormat.count(d.orders, 'pedido', 'pedidos')}',
        ),
    ];
  }
}
