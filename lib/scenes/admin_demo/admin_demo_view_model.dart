import 'package:core/core.dart';
import 'package:design_system/design_system.dart';
import 'package:flutter/foundation.dart';

import '../../app/admin_format.dart';
import '../../app/inter_screens/error_catalog.dart';
import '../../app/inter_screens/forced_inter_screen_host.dart';
import '../../app/inter_screens/inter_screen_controller.dart';
import '../../app/inter_screens/inter_screen_priority.dart';
import '../../app/inter_screens/inter_screen_texts.dart';
import '../../app/safe_change_notifier.dart';
import 'admin_demo_coordinator.dart';
import 'admin_demo_server.dart';

/// Uma operação de demonstração (botão da aba).
@immutable
class DemoOperation {
  const DemoOperation(this.label, this.run, {this.done = 'Feito.'});
  final String label;
  final Future<void> Function() run;
  final String done;
}

/// Aba Demonstração do ADM (024 US4, FR-013): escolher o pedido, operar nele e nas operações
/// gerais, e forçar cada inter tela de erro da 004. Cada operação passa pelo servidor, que
/// registra na auditoria.
class AdminDemoViewModel extends ChangeNotifier with SafeChangeNotifier, InterScreenController {
  AdminDemoViewModel({required AdminDemoServer server, required AdminDemoCoordinator coordinator})
      : _server = server,
        _coordinator = coordinator;

  final AdminDemoServer _server;
  final AdminDemoCoordinator _coordinator;

  List<AdminOrderSummary> _orders = const [];
  String? _selectedId;
  String? _running;

  List<AdminOrderSummary> get orders => _orders;
  AdminOrderSummary? get selected => _orders.where((o) => o.id == _selectedId).firstOrNull;
  bool get isRunning => _running != null;

  Future<void> load() async {
    final error = await runBlocking(InterScreenTexts.adminDemo, _server.recentOrders, _setOrders);
    if (error != null) _fail(error);
  }

  void _setOrders(List<AdminOrderSummary> list) {
    _orders = list;
    if (_selectedId == null || !list.any((o) => o.id == _selectedId)) _selectedId = list.firstOrNull?.id;
    notifyListeners();
  }

  void select(String id) {
    _selectedId = id;
    notifyListeners();
  }

  Future<void> run(DemoOperation op) async {
    if (_running != null) return;
    _running = op.label;
    notifyListeners();
    try {
      await op.run();
      _coordinator.showMessage(AppMessageFactory.success(op.done));
      _setOrders(await _server.recentOrders());
    } on ApiException catch (e) {
      _fail(e);
    } finally {
      _running = null;
      notifyListeners();
    }
  }

  Future<void> reset() async {
    if (!await _coordinator.confirmReset()) return;
    _running = 'reset';
    notifyListeners();
    try {
      await _server.resetDemo();
      _coordinator.showMessage(AppMessageFactory.success('Dados de demonstração restaurados.'));
      _coordinator.afterReset();
    } on ApiException catch (e) {
      _fail(e);
    } finally {
      _running = null;
      notifyListeners();
    }
  }

  void _fail(ApiException e) {
    if (e.code == 'forbidden') {
      _coordinator.accessDenied();
    } else if (e.statusCode == 401) {
      _coordinator.sessionExpired();
    } else {
      _coordinator.showMessage(AppMessageFactory.error(
          e.code == 'demo_disabled' || e.code.startsWith('pix_') || e.code == 'invalid_order_state'
              ? e.message
              : ErrorCatalog.resolve(e).title));
    }
  }

  // ------------------------------------------------------------- inter telas

  /// Inter telas de erro da 004 (decisão do dono, 2026-12-04): o ADM envia, e elas aparecem para
  /// todas as contas de cliente e entregador, nunca para o ADM. A sessão expirada não entra, porque
  /// tiraria todo mundo da conta.
  Future<void> force(String code, String label) async {
    if (isRunning) return;
    _running = code;
    notifyListeners();
    try {
      await _server.forceInterScreen(code);
      _coordinator.showMessage(AppMessageFactory.success('"$label" enviada a todos os clientes e entregadores.'));
    } on ApiException catch (e) {
      _fail(e);
    } finally {
      _running = null;
      notifyListeners();
    }
  }

  /// As ações das inter telas forçadas (Voltar ao cardápio, Ir para o início) só voltam à aba.
  @override
  void onInterScreenAction(InterScreenAction action) {
    if (action == InterScreenAction.goLogin) _coordinator.sessionExpired();
  }

  // ------------------------------------------------------------- componentes

  TopBarViewModel get topBar => TopBarFactory.back(title: 'Demonstração', onBack: _coordinator.close);

  List<SelectableChipViewModel> get orderChips => [
        for (final o in _orders)
          SelectableChipFactory.category(
              label: '${o.number} · ${AdminFormat.status(o.status)}',
              isSelected: o.id == _selectedId,
              isEnabled: !isRunning,
              onSelected: () => select(o.id)),
      ];

  List<DemoOperation> get orderOperations {
    final id = _selectedId;
    if (id == null) return const [];
    return [
      DemoOperation('Avançar etapa', () => _server.advance(id), done: 'Etapa avançada.'),
      DemoOperation('Responder o Pix agora (resultado sorteado)', () => _server.settlePix(id), done: 'O banco respondeu o Pix.'),
      DemoOperation('Avisar Pix a vencer', () => _server.pixExpiring(id), done: 'Aviso de 2 minutos enviado.'),
      DemoOperation('Entregador: Cliente recebeu', () => _server.courierMark(id, 'delivered')),
      DemoOperation('Entregador: Cliente ausente', () => _server.courierMark(id, 'absent')),
      DemoOperation('Entregador: Recusado', () => _server.courierMark(id, 'refused')),
      DemoOperation('Análise: nova tentativa', () => _server.reviewDecision(id, 'retry')),
      DemoOperation('Análise: cancelar', () => _server.reviewDecision(id, 'cancel')),
      DemoOperation('Análise: cancelar com estorno total', () => _server.reviewDecision(id, 'cancel_full_refund')),
      DemoOperation('Análise: encerrar', () => _server.reviewDecision(id, 'close')),
      DemoOperation('Confirmar o estorno do cancelamento', () => _server.settleCancellation(id), done: 'Estorno confirmado.'),
    ];
  }

  List<DemoOperation> get generalOperations => [
        DemoOperation('Varrer as entregas (aplicar os prazos)', () async {
          await _server.sweepDeliveries();
        }, done: 'Prazos das entregas aplicados.'),
        DemoOperation('Publicar nova versão dos termos', _server.publishTerms, done: 'Nova versão dos termos publicada.'),
      ];

  ActionButtonViewModel buttonFor(DemoOperation op) => ActionButtonFactory.outline(
        label: _running == op.label ? 'Aplicando...' : op.label,
        onPressed: isRunning ? null : () => run(op),
      );

  ActionButtonViewModel get resetButton => ActionButtonFactory.secondary(
        label: 'Restaurar os dados de demonstração',
        isLoading: _running == 'reset',
        isEnabled: !isRunning,
        onPressed: reset,
      );

  List<ActionButtonViewModel> get forceButtons => [
        for (final (code, label, _) in ForcedInterScreens.all)
          ActionButtonFactory.outline(
            label: _running == code ? 'Enviando...' : 'Forçar para todos: $label',
            onPressed: isRunning ? null : () => force(code, label),
          ),
      ];
}
