import 'dart:async';

import 'package:core/core.dart';
import 'package:design_system/design_system.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart' show Icons;

import '../../app/admin_format.dart';
import '../../app/admin_scene.dart';
import '../../app/inter_screens/inter_screen_controller.dart';
import '../../app/inter_screens/inter_screen_priority.dart';
import '../../app/inter_screens/inter_screen_texts.dart';
import '../../app/safe_change_notifier.dart';
import 'admin_chats_coordinator.dart';
import 'admin_chats_server.dart';

/// Chats das entregas para o ADM (029 US4): só leitura. Uma busca só: número do pedido (só
/// dígitos), @usuário do cliente ou o nome do entregador. Cada leitura vai ao registro.
class AdminChatsViewModel extends ChangeNotifier with SafeChangeNotifier, InterScreenController, AdminErrorHandling {
  AdminChatsViewModel({
    required AdminChatsServer server,
    required AdminChatsCoordinator coordinator,
    this.debounce = const Duration(milliseconds: 350),
  })  : _server = server,
        _coordinator = coordinator;

  final AdminChatsServer _server;
  final AdminChatsCoordinator _coordinator;
  final Duration debounce;

  @override
  AdminSceneCoordinator get adminCoordinator => _coordinator;

  static const emptyText = 'Nenhuma conversa encontrada.';
  static const hint = 'Número do pedido, @usuário do cliente ou nome do entregador';

  String _query = '';
  List<AdminChatRow> _items = const [];
  String? _cursor;
  Timer? _timer;

  List<AdminChatRow> get items => _items;
  bool get hasMore => _cursor != null;

  /// Separa a busca: "1003" → pedido; "@ana" → usuário; o resto → entregador.
  ({String? courier, String? order, String? username}) get filters {
    final q = _query.trim();
    if (q.isEmpty) return (courier: null, order: null, username: null);
    if (RegExp(r'^[0-9]{1,12}$').hasMatch(q)) return (courier: null, order: q, username: null);
    if (q.startsWith('@')) return (courier: null, order: null, username: q.substring(1));
    return (courier: q, order: null, username: null);
  }

  Future<({List<AdminChatRow> items, String? nextCursor})> _fetch(String? cursor) {
    final f = filters;
    return _server.list(courier: f.courier, order: f.order, username: f.username, cursor: cursor);
  }

  Future<void> load() async {
    final error = await runBlocking(InterScreenTexts.adminChats, () => _fetch(null), (({List<AdminChatRow> items, String? nextCursor}) r) {
      _items = r.items;
      _cursor = r.nextCursor;
      notifyListeners();
    });
    if (error != null) handleAdminError(error);
  }

  void search(String text) {
    _query = text;
    _timer?.cancel();
    _timer = Timer(debounce, load);
  }

  Future<void> loadMore() async {
    final cursor = _cursor;
    if (cursor == null) return;
    try {
      final r = await _fetch(cursor);
      _items = [..._items, ...r.items];
      _cursor = r.nextCursor;
      notifyListeners();
    } on ApiException catch (e) {
      handleAdminError(e);
    }
  }

  @override
  void onInterScreenAction(InterScreenAction action) => handleAdminInterScreenAction(action);

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  // ------------------------------------------------------------- componentes

  TopBarViewModel get topBar => TopBarFactory.back(title: 'Chats', onBack: _coordinator.close);

  AppTextFieldViewModel get searchField =>
      AppTextFieldFactory.text(label: 'Buscar', hint: hint, initialValue: _query, maxLength: 40, onChanged: search);

  static String stateLabel(ChatState s) => switch (s) {
        ChatState.open => 'aberta',
        ChatState.closed => 'encerrada',
        ChatState.notOpen => 'ainda não aberta',
      };

  List<AdminMenuTileViewModel> get tiles => [
        for (final c in _items)
          AdminMenuTileFactory.make(
            icon: Icons.chat_outlined,
            title: 'Pedido ${c.number}${c.customerUsername == null ? '' : ' · @${c.customerUsername}'}',
            subtitle: '${c.courierName ?? 'Sem entregador'} · ${c.messageCount} '
                '${c.messageCount == 1 ? 'mensagem' : 'mensagens'} · ${stateLabel(c.state)} · ${AdminFormat.dateTime(c.date)}',
            onTap: () => _coordinator.openChat(c.orderId),
          ),
      ];

  ActionButtonViewModel get moreButton => ActionButtonFactory.outline(label: 'Ver mais', onPressed: loadMore);
}
