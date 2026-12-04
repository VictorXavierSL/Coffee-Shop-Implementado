import 'dart:async';

import 'package:core/core.dart';
import 'package:design_system/design_system.dart';
import 'package:flutter/material.dart';

import '../../app/admin_format.dart';
import '../../app/inter_screens/inter_screen_controller.dart';
import '../../app/inter_screens/inter_screen_priority.dart';
import '../../app/inter_screens/inter_screen_texts.dart';
import '../../app/safe_change_notifier.dart';
import 'admin_home_coordinator.dart';
import 'admin_home_server.dart';

/// Início do Painel de ADM (024 US2): quatro índices do dia, atualizados a cada 30 s, com
/// "Atualizado às HH:MM". Sem rede na atualização automática, fica o último valor. Menu com os
/// itens já prontos (cada spec acrescenta o seu) e "Sair".
class AdminHomeViewModel extends ChangeNotifier with SafeChangeNotifier, InterScreenController {
  AdminHomeViewModel({
    required AdminHomeServer server,
    required AdminHomeCoordinator coordinator,
    this.refreshEvery = const Duration(seconds: 30),
  })  : _server = server,
        _coordinator = coordinator;

  final AdminHomeServer _server;
  final AdminHomeCoordinator _coordinator;
  final Duration refreshEvery;

  AdminDashboard? _dashboard;
  bool _demoEnabled = false;
  bool _stale = false;
  Timer? _timer;

  AdminDashboard? get dashboard => _dashboard;
  bool get demoEnabled => _demoEnabled;

  /// A última atualização automática falhou: o valor mostrado é o anterior.
  bool get isStale => _stale;

  String get updatedLabel {
    final d = _dashboard;
    if (d == null) return '';
    return 'Atualizado às ${AdminFormat.hhmm(d.computedAt)}${_stale ? ' · sem conexão' : ''}';
  }

  Future<void> load() async {
    await runBlocking(InterScreenTexts.adminHome, () async => (await _server.dashboard(), await _server.demoInfo()),
        ((AdminDashboard, AdminDemoInfo) r) {
      _dashboard = r.$1;
      _demoEnabled = r.$2.enabled;
      _stale = false;
      notifyListeners();
    });
    _timer?.cancel();
    _timer = Timer.periodic(refreshEvery, (_) => refresh());
  }

  /// Atualização automática: sem loading; falha de rede mantém o último valor.
  Future<void> refresh() async {
    try {
      _dashboard = await _server.dashboard();
      _stale = false;
    } on ApiException catch (e) {
      if (_denied(e)) return;
      _stale = true;
    }
    notifyListeners();
  }

  bool _denied(ApiException e) {
    if (e.code == 'forbidden') {
      _timer?.cancel();
      _coordinator.accessDenied();
      return true;
    }
    if (e.statusCode == 401) {
      _timer?.cancel();
      _coordinator.sessionExpired();
      return true;
    }
    return false;
  }

  Future<void> logout() async {
    _timer?.cancel();
    await _server.logout();
    _coordinator.loggedOut();
  }

  @override
  void onInterScreenAction(InterScreenAction action) {
    if (action == InterScreenAction.goLogin) _coordinator.sessionExpired();
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  // ------------------------------------------------------------- componentes

  TopBarViewModel get topBar => TopBarFactory.title(title: 'Painel ADM');

  /// Ordem do FR-003. "Vendas do dia" abre o dashboard no "Hoje" (027); "Análises humanas" abre a
  /// fila de revisão (025).
  List<StatTileViewModel> get stats {
    final d = _dashboard;
    if (d == null) return const [];
    return [
      StatTileFactory.make(
          value: Formatters.money(d.salesToday),
          label: 'Vendas do dia',
          icon: Icons.payments_outlined,
          onTap: _coordinator.openDashboard),
      StatTileFactory.make(
          value: '${d.ordersToday}',
          label: 'Pedidos do dia',
          icon: Icons.receipt_long_outlined,
          onTap: () => _coordinator.openOrders(AdminOrderFilter.today)),
      StatTileFactory.make(
          value: '${d.openOrders}',
          label: 'Pedidos em aberto',
          icon: Icons.local_shipping_outlined,
          onTap: () => _coordinator.openOrders(AdminOrderFilter.open)),
      StatTileFactory.make(
          value: '${d.pendingReviews}',
          label: 'Análises humanas',
          icon: Icons.fact_check_outlined,
          highlight: d.pendingReviews > 0,
          onTap: _coordinator.openReviews),
    ];
  }

  List<AdminMenuTileViewModel> get menu => [
        AdminMenuTileFactory.make(
            icon: Icons.insights_outlined,
            title: 'Dashboard',
            subtitle: 'Lucro, mais pedidos, mais bem avaliados e regiões',
            onTap: _coordinator.openDashboard),
        AdminMenuTileFactory.make(
            icon: Icons.receipt_long_outlined,
            title: 'Pedidos',
            subtitle: 'Do dia, em aberto e por etapa',
            onTap: () => _coordinator.openOrders(AdminOrderFilter.today)),
        AdminMenuTileFactory.make(
            icon: Icons.fact_check_outlined,
            title: 'Revisões',
            subtitle: 'Análise humana das entregas',
            count: _dashboard?.pendingReviews,
            onTap: _coordinator.openReviews),
        AdminMenuTileFactory.make(
            icon: Icons.local_cafe_outlined,
            title: 'Cardápio',
            subtitle: 'Produtos, preço e custo, categorias e adicionais',
            onTap: _coordinator.openMenu),
        AdminMenuTileFactory.make(
            icon: Icons.local_offer_outlined,
            title: 'Promoções e cupons',
            subtitle: 'Banner, cupons e compatibilidade',
            onTap: _coordinator.openPromotions),
        AdminMenuTileFactory.make(
            icon: Icons.tune_rounded,
            title: 'Taxas',
            subtitle: 'Entrega pela distância e cancelamento',
            onTap: _coordinator.openFees),
        AdminMenuTileFactory.make(
            icon: Icons.people_alt_outlined,
            title: 'Usuários',
            subtitle: 'Busca, suspensão, análise e papéis',
            onTap: _coordinator.openUsers),
        AdminMenuTileFactory.make(
            icon: Icons.delivery_dining_outlined,
            title: 'Entregadores',
            subtitle: 'Contas de entrega e contadores',
            onTap: () => _coordinator.openUsers(couriers: true)),
        AdminMenuTileFactory.make(
            icon: Icons.star_outline_rounded,
            title: 'Avaliações',
            subtitle: 'Bloquear, destacar e excluir',
            onTap: _coordinator.openRatings),
        AdminMenuTileFactory.make(
            icon: Icons.chat_outlined,
            title: 'Chats',
            subtitle: 'Conversas das entregas, só leitura',
            onTap: _coordinator.openChats),
        AdminMenuTileFactory.make(
            icon: Icons.monitor_heart_outlined,
            title: 'Status do servidor',
            subtitle: 'Serviços, números e erros das últimas 24 horas',
            onTap: _coordinator.openStatus),
        AdminMenuTileFactory.make(
            icon: Icons.history_rounded,
            title: 'Registro de ações',
            subtitle: 'Quem fez o quê, com o antes e o depois',
            onTap: _coordinator.openAudit),
        if (_demoEnabled)
          AdminMenuTileFactory.make(
              icon: Icons.science_outlined,
              title: 'Demonstração',
              subtitle: 'Operações de teste e inter telas',
              onTap: _coordinator.openDemo),
      ];

  ShortcutRowViewModel get logoutRow =>
      ShortcutRowFactory.make(icon: Icons.logout_rounded, label: 'Sair', destructive: true, onTap: logout);
}
