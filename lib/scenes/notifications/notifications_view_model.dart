import 'package:core/core.dart';
import 'package:design_system/design_system.dart';
import 'package:flutter/foundation.dart';

import '../../app/inter_screens/error_catalog.dart';
import '../../app/inter_screens/inter_screen_controller.dart';
import '../../app/inter_screens/inter_screen_priority.dart';
import '../../app/inter_screens/inter_screen_texts.dart';
import '../../app/safe_change_notifier.dart';
import 'notifications_coordinator.dart';
import 'notifications_server.dart';

/// Lista das notificações (020 US1): 20 por vez, não lidas destacadas, "há 5 min", "Marcar todas
/// como lidas"; tocar marca como lida e abre o assunto.
class NotificationsViewModel extends ChangeNotifier with SafeChangeNotifier, InterScreenController {
  NotificationsViewModel({
    required NotificationsServer server,
    required NotificationsCoordinator coordinator,
    this.onReadChanged,
    DateTime Function()? clock,
  })  : _server = server,
        _coordinator = coordinator,
        _clock = clock ?? DateTime.now;

  final NotificationsServer _server;
  final NotificationsCoordinator _coordinator;
  final DateTime Function() _clock;

  /// Depois de marcar como lida: o contador da aba pergunta de novo ao servidor
  /// (`NotificationPoller.poll`), que conhece todas as não lidas, não só as da página.
  final VoidCallback? onReadChanged;

  static const empty = 'Nenhuma notificação por enquanto.';
  static const moreArea = 'notifications_more';

  final List<AppNotification> _items = [];
  String? _next;
  bool _loaded = false;
  String? _loadError;
  String? _moreError;

  List<AppNotification> get items => List.unmodifiable(_items);
  bool get canLoadMore => _next != null && !isCompactLoading(moreArea);
  bool get isLoadingMore => isCompactLoading(moreArea);
  String? get moreError => _moreError;
  bool get hasUnread => _items.any((n) => !n.read);
  int get unreadInList => _items.where((n) => !n.read).length;

  Future<void> load() async {
    _loadError = null;
    final error = await runBlocking(InterScreenTexts.notifications, () => _server.page(), (NotificationPage page) {
      _items
        ..clear()
        ..addAll(page.items);
      _next = page.nextCursor;
      _loaded = true;
      notifyListeners();
    });
    if (error != null && !_loaded) {
      _loadError = ErrorCatalog.resolve(error).title;
      notifyListeners();
    }
  }

  /// As próximas 20 (loading compacto no fim da lista; falha não apaga o que já veio).
  Future<void> loadMore() async {
    final cursor = _next;
    if (cursor == null || isLoadingMore) return;
    _moreError = null;
    final error = await runCompact(moreArea, () => _server.page(cursor: cursor), (NotificationPage page) {
      final seen = {for (final n in _items) n.id};
      _items.addAll(page.items.where((n) => !seen.contains(n.id)));
      _next = page.nextCursor;
      notifyListeners();
    });
    if (error != null) {
      _moreError = InterScreenTexts.unexpectedTitle;
      notifyListeners();
    }
  }

  /// Toque: marca como lida (sem esperar) e abre o assunto (SC-002: 2 toques desde a aba).
  Future<void> open(AppNotification n) async {
    if (!n.read) {
      _replace(n.copyWith(read: true));
      _server.markRead(n.id).then((_) => onReadChanged?.call(), onError: (Object e) {
        if (e is ApiException && e.statusCode == 401) _coordinator.sessionExpired();
      });
    }
    await _coordinator.open(n);
  }

  Future<void> markAllRead() async {
    if (!hasUnread) return;
    final before = List.of(_items);
    for (var i = 0; i < _items.length; i++) {
      _items[i] = _items[i].copyWith(read: true);
    }
    notifyListeners();
    try {
      await _server.markAllRead();
      onReadChanged?.call();
    } on ApiException catch (e) {
      if (e.statusCode == 401) return _coordinator.sessionExpired();
      _rollback(before, e);
    } on Object catch (e) {
      _rollback(before, e);
    }
  }

  void _rollback(List<AppNotification> before, Object error) {
    _items
      ..clear()
      ..addAll(before);
    _coordinator.showMessage(AppMessageFactory.error('Não foi possível marcar como lidas. Tente de novo.'));
    notifyListeners();
  }

  void _replace(AppNotification n) {
    final i = _items.indexWhere((x) => x.id == n.id);
    if (i >= 0) _items[i] = n;
    notifyListeners();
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

  // ---------------------------------------------------------------- derivados

  /// "agora", "há 5 min", "há 2 h", "ontem" ou a data.
  String timeLabel(DateTime at) {
    final now = _clock();
    final d = now.difference(at.toLocal());
    if (d.inMinutes < 1) return 'agora';
    if (d.inMinutes < 60) return 'há ${d.inMinutes} min';
    if (d.inHours < 24) return 'há ${d.inHours} h';
    if (d.inHours < 48) return 'ontem';
    return Formatters.date(at.toLocal());
  }

  List<NotificationTileViewModel> get tiles => [
        for (final n in _items)
          NotificationTileFactory.make(
            type: n.type,
            title: n.title,
            body: n.body,
            timeLabel: timeLabel(n.createdAt),
            unread: !n.read,
            onTap: () => open(n),
          ),
      ];

  TopBarViewModel get topBar => TopBarFactory.back(title: 'Notificações', onBack: _coordinator.close);

  StateViewViewModel? get contentState {
    if (_loadError != null) return StateViewFactory.error(message: _loadError!, onRetry: load);
    if (_loaded && _items.isEmpty) return StateViewFactory.empty(title: empty);
    return null;
  }
}
