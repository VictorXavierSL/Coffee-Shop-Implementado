import 'package:core/core.dart';
import 'package:design_system/design_system.dart';
import 'package:flutter/material.dart';

import '../../app/inter_screens/error_catalog.dart';
import '../../app/inter_screens/inter_screen_controller.dart';
import '../../app/inter_screens/inter_screen_priority.dart';
import '../../app/inter_screens/inter_screen_texts.dart';
import '../../app/safe_change_notifier.dart';
import 'profile_coordinator.dart';
import 'profile_server.dart';

/// Atalho extra da conta, ligado pelas partes da onda 6 (011-B, 022-B, 021-B) na Factory.
typedef ProfileShortcut = ({IconData icon, String label, VoidCallback onTap});

/// Tela de usuário (010): caneca com a foto, dados, histórico de compras (10 por vez) e atalhos.
class ProfileViewModel extends ChangeNotifier with SafeChangeNotifier, InterScreenController {
  ProfileViewModel({
    required ProfileServer server,
    required ProfileCoordinator coordinator,
    required ThemeController theme,
    ImageProvider? Function(String? avatarUrl)? imageFor,
    this.accountShortcuts = const [],
    this.privacyShortcuts = const [],
    ValueNotifier<bool>? sounds,
  })  : _sounds = sounds,
        _server = server,
        _coordinator = coordinator,
        _theme = theme,
        _imageFor = imageFor ?? ((_) => null);

  final ProfileServer _server;
  final ProfileCoordinator _coordinator;
  final ThemeController _theme;
  final ImageProvider? Function(String? avatarUrl) _imageFor;

  /// 012: "Sons do app" (`null` = sem o atalho).
  final ValueNotifier<bool>? _sounds;

  /// Meus cartões (011-B) e Meus cupons (022-B): só os das partes já implementadas (US4-3).
  final List<ProfileShortcut> accountShortcuts;

  /// Seção "Termos, privacidade e créditos" (021-B).
  final List<ProfileShortcut> privacyShortcuts;

  static const historyArea = 'profile_history';
  static const emptyHistory = 'Você ainda não fez pedidos';

  User? _user;
  final List<OrderSummary> _orders = [];
  String? _next;
  bool _historyLoaded = false;
  String? _historyError;

  User? get user => _user;
  List<OrderSummary> get orders => List.unmodifiable(_orders);
  bool get isLoadingHistory => isCompactLoading(historyArea);
  bool get canLoadMore => _next != null && !isLoadingHistory && _historyError == null;
  String? get historyError => _historyError;
  bool get showEmptyHistory => _historyLoaded && _orders.isEmpty && _historyError == null;

  Future<void> load() async {
    final error = await runBlocking(InterScreenTexts.profile, _server.me, (User u) {
      _user = u;
      notifyListeners();
    });
    if (error == null) await _loadHistory(reset: true);
  }

  /// Falha só no histórico: os dados continuam e o histórico mostra o erro compacto (FR-013).
  Future<void> _loadHistory({required bool reset}) async {
    final cursor = reset ? null : _next;
    _historyError = null;
    notifyListeners();
    final error = await runCompact(historyArea, () => _server.history(cursor: cursor), (OrderHistoryPage page) {
      if (reset) _orders.clear();
      final seen = {for (final o in _orders) o.id};
      _orders.addAll(page.items.where((o) => !seen.contains(o.id)));
      _next = page.nextCursor;
      _historyLoaded = true;
      notifyListeners();
    });
    if (error != null) {
      if (error.statusCode == 401) return _coordinator.sessionExpired();
      _historyError = ErrorCatalog.resolve(error).title;
      notifyListeners();
    }
  }

  /// Os próximos 10 (rolagem infinita).
  Future<void> loadMore() async {
    if (!canLoadMore) return;
    await _loadHistory(reset: false);
  }

  Future<void> retryHistory() => _loadHistory(reset: _orders.isEmpty);

  Future<void> edit() async {
    final current = _user;
    if (current == null) return;
    final updated = await _coordinator.editProfile(current);
    // Foto e endereço salvam na hora; busca de novo para mostrar tudo como está no servidor.
    final error = await runCompact('profile_me', _server.me, (User u) {
      _user = u;
      notifyListeners();
    });
    if (error != null && updated != null) {
      _user = updated;
      notifyListeners();
    }
  }

  Future<void> openOrder(OrderSummary o) => _coordinator.openOrder(o.id);

  void toggleTheme() {
    _theme.toggle();
    notifyListeners();
  }

  /// 012 FR-007: liga e desliga todos os sons do app; a escolha fica no aparelho.
  void toggleSounds() {
    final s = _sounds;
    if (s == null) return;
    s.value = !s.value;
    notifyListeners();
  }

  Future<void> logout() async {
    if (await _coordinator.confirmLogout()) _coordinator.exit(ProfileExit.logout);
  }

  @override
  void onInterScreenAction(InterScreenAction action) {
    switch (action) {
      case InterScreenAction.goLogin:
        _coordinator.sessionExpired();
      case InterScreenAction.goHome || InterScreenAction.goMenu:
        _coordinator.exit(ProfileExit.catalog);
      case _:
        break;
    }
  }

  // ---------------------------------------------------------------- derivados

  ProfileMugViewModel? get mug {
    final u = _user;
    if (u == null) return null;
    return ProfileMugFactory.make(name: u.name, image: _imageFor(u.avatarUrl), onTap: edit);
  }

  static const _months = ['jan', 'fev', 'mar', 'abr', 'mai', 'jun', 'jul', 'ago', 'set', 'out', 'nov', 'dez'];

  /// "Cliente desde nov/2026".
  static String memberSinceLabel(DateTime at) {
    final local = at.toLocal();
    return '${_months[local.month - 1]}/${local.year}';
  }

  static String providerLabel(AuthProvider p) => switch (p) {
        AuthProvider.google => 'Google',
        AuthProvider.apple => 'Apple',
        _ => '',
      };

  /// Linhas de dados abaixo da caneca (FR-003).
  List<({String label, String value})> get infoRows {
    final u = _user;
    if (u == null) return const [];
    final provider = providerLabel(u.provider);
    final address = u.deliveryAddress;
    return [
      (label: 'E-mail', value: provider.isEmpty ? u.email : '${u.email} · $provider'),
      (
        label: 'Endereço padrão',
        value: address == null ? 'Não cadastrado' : address.formatted
      ),
      (label: 'Cliente desde', value: memberSinceLabel(u.memberSince)),
    ];
  }

  static String statusLabel(OrderStatus s) => switch (s) {
        OrderStatus.placed => 'Recebido',
        OrderStatus.preparing => 'Em preparo',
        OrderStatus.awaitingCourier => 'Esperando o entregador',
        OrderStatus.onTheWay => 'A caminho',
        OrderStatus.atDoor => 'Na porta',
        OrderStatus.delivered => 'Entregue',
        OrderStatus.completed => 'Concluído',
        OrderStatus.readyForPickup => 'Pronto para retirar',
        OrderStatus.pickedUp => 'Retirado',
        OrderStatus.cancelled => 'Cancelado',
        OrderStatus.awaitingPayment => 'Aguardando pagamento',
        OrderStatus.notPaid => 'Não pago',
      };

  static OrderStatusTone toneOf(OrderStatus s) => switch (s) {
        OrderStatus.delivered || OrderStatus.completed || OrderStatus.pickedUp => OrderStatusTone.ok,
        OrderStatus.cancelled || OrderStatus.notPaid => OrderStatusTone.bad,
        _ => OrderStatusTone.neutral,
      };

  List<OrderHistoryTileViewModel> get historyTiles => [
        for (final o in _orders)
          OrderHistoryTileFactory.make(
            number: o.number,
            dateLabel: Formatters.date(o.createdAt.toLocal()),
            itemsLabel: o.itemsSummary,
            totalLabel: Formatters.money(o.total),
            statusLabel: statusLabel(o.status),
            tone: toneOf(o.status),
            onTap: () => openOrder(o),
          ),
      ];

  StateViewViewModel? get historyState {
    if (_historyError != null) return StateViewFactory.error(message: _historyError!, onRetry: retryHistory);
    if (showEmptyHistory) {
      return StateViewFactory.empty(
        title: emptyHistory,
        actionLabel: 'Ver cardápio',
        onAction: () => _coordinator.exit(ProfileExit.catalog),
      );
    }
    return null;
  }

  /// Atalhos da conta (US4): Favoritos, os das partes da onda 6, Sons do app (012), Tema e Sair.
  List<ShortcutRowViewModel> get shortcuts => [
        ShortcutRowFactory.make(
            icon: Icons.favorite_border_rounded, label: 'Favoritos', onTap: () => _coordinator.exit(ProfileExit.favorites)),
        for (final s in accountShortcuts) ShortcutRowFactory.make(icon: s.icon, label: s.label, onTap: s.onTap),
        if (_sounds != null)
          ShortcutRowFactory.make(
            icon: _sounds.value ? Icons.volume_up_outlined : Icons.volume_off_outlined,
            label: 'Sons do app',
            trailing: _sounds.value ? 'Ligado' : 'Desligado',
            onTap: toggleSounds,
          ),
        ShortcutRowFactory.make(
          icon: _theme.isDark ? Icons.light_mode_outlined : Icons.dark_mode_outlined,
          label: 'Tema escuro',
          trailing: _theme.isDark ? 'Ligado' : 'Desligado',
          onTap: toggleTheme,
        ),
        ShortcutRowFactory.make(icon: Icons.logout_rounded, label: 'Sair', destructive: true, onTap: logout),
      ];

  List<ShortcutRowViewModel> get privacyRows => [
        for (final s in privacyShortcuts) ShortcutRowFactory.make(icon: s.icon, label: s.label, onTap: s.onTap),
      ];

  TopBarViewModel get topBar => TopBarFactory.back(title: 'Perfil', onBack: () => _coordinator.exit(ProfileExit.catalog));
}
