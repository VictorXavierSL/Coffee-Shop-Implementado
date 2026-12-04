import 'package:core/core.dart';
import 'package:design_system/design_system.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart' show IconData, Icons;

import '../../app/admin_scene.dart';
import '../../app/inter_screens/inter_screen_controller.dart';
import '../../app/inter_screens/inter_screen_priority.dart';
import '../../app/inter_screens/inter_screen_texts.dart';
import '../../app/location/location_source.dart';
import '../../app/location/navigation_launcher.dart';
import '../../app/pending_marks.dart';
import '../../app/safe_change_notifier.dart';
import '../courier_home/courier_home_server.dart';
import '../courier_home/courier_home_view_model.dart';
import 'courier_delivery_coordinator.dart';

/// Opções na porta (028 US3).
enum DoorOutcome {
  received('Cliente recebeu', CourierMarkKind.received, BigActionTone.success, Icons.check_circle_rounded),
  absent('Cliente ausente', CourierMarkKind.absent, BigActionTone.warning, Icons.person_off_rounded),
  refused('Recusado', CourierMarkKind.refused, BigActionTone.danger, Icons.block_rounded);

  const DoorOutcome(this.label, this.kind, this.tone, this.icon);
  final String label;
  final CourierMarkKind kind;
  final BigActionTone tone;
  final IconData icon;
}

/// Entrega aberta (028 US2–US3): primeiro nome, endereço, itens com a personalização, mapa com o
/// destino e a posição, "Abrir no app de navegação", "Cheguei", as três opções na porta com
/// `Confirmar: <opção>?` e "Tentar de novo" depois do ausente. Toda marcação passa pela fila local
/// (id e hora do toque): sem internet, fica guardada e vai depois.
class CourierDeliveryViewModel extends ChangeNotifier with SafeChangeNotifier, InterScreenController, AdminErrorHandling {
  CourierDeliveryViewModel({
    required this.orderId,
    required CourierHomeServer server,
    required CourierDeliveryCoordinator coordinator,
    required LocationSource location,
    required NavigationLauncher navigation,
    required PendingMarks pending,
  })  : _server = server,
        _coordinator = coordinator,
        _location = location,
        _navigation = navigation,
        _pending = pending;

  final String orderId;
  final CourierHomeServer _server;
  final CourierDeliveryCoordinator _coordinator;
  final LocationSource _location;
  final NavigationLauncher _navigation;
  final PendingMarks _pending;

  @override
  AdminSceneCoordinator get adminCoordinator => _coordinator;

  static const store = (lat: -10.1845, lng: -48.3336);
  static const savedOffline = 'Sem internet: a marcação foi guardada e vai ser enviada quando a conexão voltar.';
  static const navigationFailed = 'Nenhum app de navegação abriu. Siga pelo mapa.';
  static const doneText = 'Entrega registrada.';

  CourierDelivery? _delivery;
  LocationFix? _fix;

  CourierDelivery? get delivery => _delivery;
  LocationFix? get fix => _fix;
  bool get simulated => _location.simulated;
  bool get pendingHere => _pending.hasFor(orderId);

  Future<void> load() async {
    final error = await runBlocking(InterScreenTexts.courierDelivery, _server.deliveries, (List<CourierDelivery> list) {
      _delivery = list.where((d) => d.orderId == orderId).firstOrNull;
      notifyListeners();
    });
    if (error != null) handleAdminError(error);
    if (error == null && _delivery == null) _coordinator.close(); // já saiu das minhas entregas
    if (!simulated) {
      _fix = await _location.current();
      notifyListeners();
    }
  }

  Future<void> openNavigation() async {
    final d = _delivery?.destination;
    if (d == null) return;
    if (!await _navigation.open(d.lat, d.lng)) _coordinator.showMessage(AppMessageFactory.error(navigationFailed));
  }

  Future<void> arrived() => _mark(CourierMarkKind.arrived);
  Future<void> tryAgain() => _mark(CourierMarkKind.retry);

  /// Folha com as três opções; cada uma pede `Confirmar: <opção>?` antes de salvar.
  Future<void> chooseOutcome() async {
    final picked = await _coordinator.chooseOutcome((pick) => OutcomeSheetFactory.make(
          title: 'Como foi na porta?',
          options: [
            for (final o in DoorOutcome.values)
              OutcomeOption(label: o.label, icon: o.icon, tone: o.tone, onSelected: () => pick(o.label)),
          ],
        ));
    if (picked == null) return;
    final outcome = DoorOutcome.values.firstWhere((o) => o.label == picked);
    final ok = await _coordinator.confirm(
        title: OutcomeSheetFactory.confirmText(outcome.label), message: _effect(outcome), confirmLabel: 'Confirmar');
    if (!ok) return;
    await _mark(outcome.kind);
  }

  static String _effect(DoorOutcome o) => switch (o) {
        DoorOutcome.received => 'Vale como a sua confirmação da entrega.',
        DoorOutcome.absent => 'O pedido não é cancelado: a loja revisa e você pode tentar de novo.',
        DoorOutcome.refused => 'O pedido é cancelado pela política de cancelamento.',
      };

  Future<void> _mark(CourierMarkKind kind) async {
    _pending.add(orderId, kind);
    final error = await runBlocking(InterScreenTexts.courierSaving,
        () => _pending.flush((m) => _server.mark(m.orderId, markId: m.markId, kind: m.kind, at: m.at)), (r) {
      final mine = r.sent.where((d) => d.orderId == orderId);
      if (mine.isNotEmpty) _delivery = mine.last;
      if (r.offline) _coordinator.showMessage(AppMessageFactory.error(savedOffline));
      for (final (_, e) in r.refused) {
        _coordinator.showMessage(AppMessageFactory.error(AdminErrorHandling.messageFor(e)));
      }
      notifyListeners();
    }, isRead: false);
    if (error != null) handleAdminError(error);
    final d = _delivery;
    if (d != null && (d.mark == 'delivered' || d.mark == 'refused' || d.status == OrderStatus.cancelled)) {
      _coordinator.showMessage(AppMessageFactory.success(doneText));
      _coordinator.close();
    }
  }

  @override
  void onInterScreenAction(InterScreenAction action) => handleAdminInterScreenAction(action);

  // ------------------------------------------------------------- componentes

  TopBarViewModel get topBar => TopBarFactory.back(title: 'Entrega ${_delivery?.number ?? ''}'.trim(), onBack: _coordinator.close);

  String get statusLabel => _delivery == null ? '' : CourierHomeViewModel.statusLabel(_delivery!);

  SimpleMapViewModel? get map {
    final d = _delivery?.destination;
    if (d == null) return null;
    final f = _fix;
    return SimpleMapFactory.delivery(
      store: store,
      destination: (lat: d.lat, lng: d.lng),
      route: [store, (lat: d.lat, lng: store.lng), (lat: d.lat, lng: d.lng)],
      courier: f == null ? null : (lat: f.lat, lng: f.lng),
      showNotice: false,
    );
  }

  List<String> get itemLines => [
        for (final i in _delivery?.items ?? const <CourierItem>[])
          '${i.quantity}× ${i.name} (${i.size})${i.customization == null ? '' : ' · ${i.customization}'}',
      ];

  /// Botões na ordem da rua.
  List<BigActionButtonViewModel> get actions {
    final d = _delivery;
    if (d == null) return const [];
    return [
      if (d.destination != null && (d.onTheWay || d.status == OrderStatus.awaitingCourier))
        BigActionButtonFactory.make(
            label: 'Abrir no app de navegação', icon: Icons.navigation_rounded, tone: BigActionTone.success, onPressed: openNavigation),
      if (d.onTheWay) BigActionButtonFactory.make(label: 'Cheguei', icon: Icons.flag_rounded, onPressed: arrived),
      if (d.onTheWay || d.atDoor)
        BigActionButtonFactory.make(
            label: 'Chat com o cliente', icon: Icons.chat_bubble_outline_rounded, onPressed: () => _coordinator.openChat(orderId)),
      if (d.atDoor && d.mark == null)
        BigActionButtonFactory.make(label: 'Registrar o resultado', icon: Icons.fact_check_rounded, onPressed: chooseOutcome),
      if (d.status == OrderStatus.delivered && d.mark == null)
        BigActionButtonFactory.make(label: 'Registrar o resultado', icon: Icons.fact_check_rounded, onPressed: chooseOutcome),
      if (d.retryAvailable)
        BigActionButtonFactory.make(label: 'Tentar de novo', icon: Icons.replay_rounded, tone: BigActionTone.warning, onPressed: tryAgain),
    ];
  }
}
