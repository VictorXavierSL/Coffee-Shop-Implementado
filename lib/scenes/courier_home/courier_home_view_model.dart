import 'dart:async';

import 'package:core/core.dart';
import 'package:design_system/design_system.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart' show Icons;

import '../../app/admin_scene.dart';
import '../../app/inter_screens/inter_screen_controller.dart';
import '../../app/inter_screens/inter_screen_priority.dart';
import '../../app/inter_screens/inter_screen_texts.dart';
import '../../app/location/location_source.dart';
import '../../app/notifications/notification_poller.dart';
import '../../app/pending_marks.dart';
import '../../app/safe_change_notifier.dart';
import 'courier_home_coordinator.dart';
import 'courier_home_server.dart';

/// Painel do entregador (028 US1): "Disponíveis" (sem dados pessoais) com "Pegar entrega",
/// "Minhas entregas" com "Devolver" antes de sair e "Iniciar viagem". Com entrega na rua, envia a
/// posição a cada 10 s (GPS no celular; no navegador, o selo "Posição simulada") e a fila das
/// marcações guardadas sem internet.
class CourierHomeViewModel extends ChangeNotifier with SafeChangeNotifier, InterScreenController, AdminErrorHandling {
  CourierHomeViewModel({
    required CourierHomeServer server,
    required CourierHomeCoordinator coordinator,
    required LocationSource location,
    required PendingMarks pending,
    NotificationPoller? notifications,
    this.tick = const Duration(seconds: 10),
  })  : _notifications = notifications,
        _server = server,
        _coordinator = coordinator,
        _location = location,
        _pending = pending;

  final CourierHomeServer _server;
  final CourierHomeCoordinator _coordinator;
  final LocationSource _location;
  final PendingMarks _pending;
  final Duration tick;

  /// 029: avisos da 020 (chat do cliente) e as inter telas forçadas pelo ADM (024), como na Home.
  final NotificationPoller? _notifications;

  @override
  AdminSceneCoordinator get adminCoordinator => _coordinator;

  static const permissionText =
      'Usamos sua localização só durante as entregas, para guiar você e mostrar ao cliente onde o pedido está.';
  static const deniedText = 'Sem a localização, o mapa mostra só o trajeto e o cliente vê a posição simulada.';
  static const simulatedText = 'Posição simulada';
  static const emptyAvailable = 'Nenhuma entrega esperando agora.';
  static const emptyMine = 'Você ainda não pegou nenhuma entrega.';
  static const offlineText = 'Sem internet: as marcações ficam guardadas e vão quando a conexão voltar.';

  List<CourierAvailable> _available = const [];
  List<CourierDelivery> _mine = const [];
  LocationAccess? _access;
  bool _offline = false;
  Timer? _timer;

  List<CourierAvailable> get available => _available;
  List<CourierDelivery> get mine => _mine;
  LocationAccess? get access => _access;
  bool get simulated => _location.simulated;
  bool get offline => _offline || !_pending.isEmpty;
  bool get hasOnStreet => _mine.any((d) => d.onTheWay || d.atDoor);
  bool get canStart => _mine.any((d) => d.status == OrderStatus.awaitingCourier);

  Future<void> load() async {
    _notifications?.hold();
    final error = await runBlocking(InterScreenTexts.courierHome, _server.load, ((List<CourierAvailable>, List<CourierDelivery>) r) {
      _available = r.$1;
      _mine = r.$2;
      notifyListeners();
    });
    if (error != null) handleAdminError(error);
    _timer?.cancel();
    _timer = Timer.periodic(tick, (_) => onTick());
    if (hasOnStreet) await _ensureLocation();
  }

  /// Atualização sem loading (ao voltar de uma entrega e a cada 10 s).
  Future<void> refresh() async {
    try {
      final r = await _server.load();
      _available = r.$1;
      _mine = r.$2;
      _offline = false;
    } on ApiException catch (e) {
      if (leaveOnAdminError(e)) return _timer?.cancel();
      if (PendingMarks.isOffline(e)) _offline = true;
    }
    notifyListeners();
  }

  /// A cada 10 s: envia a fila, a posição (com entrega na rua) e atualiza as listas.
  Future<void> onTick() async {
    await flushPending();
    if (hasOnStreet && _access == LocationAccess.granted) {
      final fix = await _location.current();
      if (fix != null) {
        try {
          await _server.sendPosition(fix.lat, fix.lng, fix.at);
        } on ApiException catch (e) {
          if (PendingMarks.isOffline(e)) _offline = true;
        }
      }
    }
    await refresh();
  }

  Future<void> flushPending() async {
    if (_pending.isEmpty) return;
    final r = await _pending.flush((m) => _server.mark(m.orderId, markId: m.markId, kind: m.kind, at: m.at));
    _offline = r.offline;
    for (final (_, e) in r.refused) {
      _coordinator.showMessage(AppMessageFactory.error(AdminErrorHandling.messageFor(e)));
    }
    notifyListeners();
  }

  Future<void> _ensureLocation() async {
    if (_access != null) return;
    _access = await _location.ensureAccess();
    notifyListeners();
  }

  Future<void> take(String orderId) => _act(() => _server.take(orderId));
  Future<void> giveBack(String orderId) => _act(() => _server.giveBack(orderId));

  Future<void> startTrip() async {
    await _act(_server.startTrip);
    if (hasOnStreet) await _ensureLocation();
  }

  Future<void> _act(Future<Object?> Function() fn) async {
    final error = await runBlocking(InterScreenTexts.courierSaving, fn, (_) {}, isRead: false);
    if (error != null) handleAdminError(error);
    await refresh();
  }

  Future<void> open(String orderId) async {
    await _coordinator.openDelivery(orderId);
    await refresh();
  }

  Future<void> logout() async {
    _timer?.cancel();
    await _server.logout();
    _coordinator.loggedOut();
  }

  @override
  void onInterScreenAction(InterScreenAction action) => handleAdminInterScreenAction(action);

  @override
  void dispose() {
    _timer?.cancel();
    _notifications?.release();
    super.dispose();
  }

  // ------------------------------------------------------------- componentes

  TopBarViewModel get topBar => TopBarFactory.title(title: 'Painel do entregador');

  static String _distance(int? m) {
    if (m == null) return 'Distância a confirmar';
    if (m < 1000) return '$m m da loja';
    return '${(m / 1000).toStringAsFixed(1).replaceAll('.', ',')} km da loja';
  }

  static String _items(int n) => '$n ${n == 1 ? 'item' : 'itens'}';

  List<DeliveryCardViewModel> get availableCards => [
        for (final a in _available)
          DeliveryCardFactory.make(
            title: a.district,
            lines: [_distance(a.distanceM), '${_items(a.itemCount)} · esperando há ${a.waitingMinutes} min'],
            actions: [DeliveryCardAction(label: 'Pegar entrega', onTap: () => take(a.orderId), primary: true)],
          ),
      ];

  static String statusLabel(CourierDelivery d) => switch (d.status) {
        OrderStatus.awaitingCourier => 'Pega, ainda na loja',
        OrderStatus.onTheWay => 'Saiu para entrega',
        OrderStatus.atDoor => d.retryAvailable ? 'Cliente ausente: tentar de novo' : 'Na porta',
        _ => 'Aguardando o cliente confirmar',
      };

  List<DeliveryCardViewModel> get myCards => [
        for (final d in _mine)
          DeliveryCardFactory.make(
            title: '${d.customerFirstName ?? 'Cliente'} · ${d.district}',
            lines: [
              if (d.address != null) d.address!,
              _items(d.items.fold<int>(0, (a, i) => a + i.quantity)),
            ],
            badges: [statusLabel(d), if (d.assignedByAdmin) 'Designada pelo ADM', if (_pending.hasFor(d.orderId)) 'Marcação guardada'],
            onTap: () => open(d.orderId),
            actions: [
              if (d.canReturn) DeliveryCardAction(label: 'Devolver', onTap: () => giveBack(d.orderId)),
              if (!d.canReturn) DeliveryCardAction(label: 'Abrir', onTap: () => open(d.orderId), primary: true),
            ],
          ),
      ];

  BigActionButtonViewModel get startButton => BigActionButtonFactory.make(
        label: 'Iniciar viagem',
        icon: Icons.two_wheeler_rounded,
        onPressed: canStart ? startTrip : null,
      );

  /// Aviso da localização: o texto da spec, negada ou o selo do navegador.
  String? get locationNotice {
    if (simulated) return null;
    return switch (_access) {
      LocationAccess.denied || LocationAccess.deniedForever || LocationAccess.serviceOff => deniedText,
      _ => permissionText,
    };
  }

  ShortcutRowViewModel get logoutRow =>
      ShortcutRowFactory.make(icon: Icons.logout_rounded, label: 'Sair', destructive: true, onTap: logout);
}
