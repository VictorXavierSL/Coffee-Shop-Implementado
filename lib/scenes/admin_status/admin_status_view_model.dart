import 'dart:async';

import 'package:core/core.dart';
import 'package:design_system/design_system.dart';
import 'package:flutter/foundation.dart';

import '../../app/admin_format.dart';
import '../../app/admin_scene.dart';
import '../../app/inter_screens/inter_screen_controller.dart';
import '../../app/inter_screens/inter_screen_priority.dart';
import '../../app/inter_screens/inter_screen_texts.dart';
import '../../app/safe_change_notifier.dart';
import 'admin_status_coordinator.dart';
import 'admin_status_server.dart';

/// Status do servidor (027 US3): cada serviço em verde, amarelo ou vermelho (sempre com o texto),
/// tempo de resposta, pedidos por minuto, ligado desde, versões, fila de análise e os erros das
/// últimas 24 horas por código. Atualiza sozinha a cada 30 s; sem rede, fica o último valor.
/// O próprio servidor fora do ar mostra a inter tela de fora do ar da 004, não esta tela.
class AdminStatusViewModel extends ChangeNotifier with SafeChangeNotifier, InterScreenController, AdminErrorHandling {
  AdminStatusViewModel({
    required AdminStatusServer server,
    required AdminStatusCoordinator coordinator,
    this.refreshEvery = const Duration(seconds: 30),
  })  : _server = server,
        _coordinator = coordinator;

  final AdminStatusServer _server;
  final AdminStatusCoordinator _coordinator;
  final Duration refreshEvery;

  @override
  AdminSceneCoordinator get adminCoordinator => _coordinator;

  static const noErrors = 'Nenhum erro nas últimas 24 horas.';

  ServerStatus? _status;
  DateTime? _updatedAt;
  bool _stale = false;
  Timer? _timer;

  ServerStatus? get status => _status;
  bool get isStale => _stale;

  Future<void> load() async {
    final error = await runBlocking(InterScreenTexts.adminStatus, _server.status, (ServerStatus s) {
      _status = s;
      _updatedAt = DateTime.now();
      _stale = false;
      notifyListeners();
    });
    if (error != null) handleAdminError(error);
    _timer?.cancel();
    _timer = Timer.periodic(refreshEvery, (_) => refresh());
  }

  /// Atualização automática: sem loading; falha de rede mantém o último valor.
  Future<void> refresh() async {
    try {
      _status = await _server.status();
      _updatedAt = DateTime.now();
      _stale = false;
    } on ApiException catch (e) {
      if (leaveOnAdminError(e)) {
        _timer?.cancel();
        return;
      }
      _stale = true;
    }
    notifyListeners();
  }

  @override
  void onInterScreenAction(InterScreenAction action) => handleAdminInterScreenAction(action);

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  // ------------------------------------------------------------- componentes

  TopBarViewModel get topBar => TopBarFactory.back(title: 'Status do servidor', onBack: _coordinator.close);

  String get updatedLabel {
    final at = _updatedAt;
    if (at == null) return '';
    return 'Atualizado às ${AdminFormat.hhmm(at)}${_stale ? ' · sem conexão' : ''} · atualiza a cada 30 s';
  }

  static String? _history(ServiceHealth s) {
    final bad = (s.history[ServiceState.slow] ?? 0) + (s.history[ServiceState.fallback] ?? 0);
    final down = s.history[ServiceState.down] ?? 0;
    if (bad == 0 && down == 0) return null;
    return [
      if (down > 0) '24 h: fora $down ${down == 1 ? 'vez' : 'vezes'}',
      if (bad > 0) '${down > 0 ? '' : '24 h: '}amarelo $bad ${bad == 1 ? 'vez' : 'vezes'}',
    ].join(', ');
  }

  List<HealthRowViewModel> get services => [
        for (final s in _status?.services ?? const <ServiceHealth>[])
          HealthRowFactory.make(
            label: s.label,
            state: s.state.apiValue,
            latencyMs: s.latencyMs,
            simulated: s.simulated,
            extra: _history(s),
          ),
      ];

  /// Números do servidor, como pares rótulo e valor.
  List<(String, String)> get numbers {
    final s = _status;
    if (s == null) return const [];
    return [
      ('Tempo de resposta médio', '${s.averageResponseMs} ms'),
      ('Pedidos por minuto', s.ordersPerMinute.toStringAsFixed(1).replaceAll('.', ',')),
      ('Ligado desde', AdminFormat.dateTime(s.upSince)),
      ('Versão do servidor', s.serverVersion),
      ('Versão do contrato', s.contractVersion),
      ('Fila de análise humana', '${s.reviewQueue}'),
    ];
  }

  /// Erros das últimas 24 h por código do contrato, sem dados pessoais.
  List<(String, String)> get errors => [
        for (final e in _status?.errors24h ?? const <ErrorCount>[]) (e.code, '${e.count}'),
      ];
}
