import 'package:core/core.dart';
import 'package:design_system/design_system.dart';
import 'package:flutter/foundation.dart';

import '../../app/admin_format.dart';
import '../../app/admin_scene.dart';
import '../../app/inter_screens/inter_screen_controller.dart';
import '../../app/inter_screens/inter_screen_priority.dart';
import '../../app/inter_screens/inter_screen_texts.dart';
import '../../app/safe_change_notifier.dart';
import 'admin_chat_detail_coordinator.dart';
import 'admin_chat_detail_server.dart';

/// Leitura do chat de um pedido pelo ADM (029 US4): só leitura, com o nome de quem escreveu.
class AdminChatDetailViewModel extends ChangeNotifier with SafeChangeNotifier, InterScreenController, AdminErrorHandling {
  AdminChatDetailViewModel({required this.orderId, required AdminChatDetailServer server, required AdminChatDetailCoordinator coordinator})
      : _server = server,
        _coordinator = coordinator;

  final String orderId;
  final AdminChatDetailServer _server;
  final AdminChatDetailCoordinator _coordinator;

  @override
  AdminSceneCoordinator get adminCoordinator => _coordinator;

  static const readOnly = 'Só leitura. Esta leitura fica no registro de ações.';
  static const emptyText = 'Nenhuma mensagem.';

  ChatThread? _thread;
  ChatThread? get thread => _thread;

  Future<void> load() async {
    final error = await runBlocking(InterScreenTexts.adminChats, () => _server.thread(orderId), (ChatThread t) {
      _thread = t;
      notifyListeners();
    });
    if (error != null) handleAdminError(error);
  }

  @override
  void onInterScreenAction(InterScreenAction action) => handleAdminInterScreenAction(action);

  TopBarViewModel get topBar => TopBarFactory.back(title: 'Chat do pedido ${AdminFormat.orderNumber(orderId)}', onBack: _coordinator.close);

  List<ChatBubbleViewModel> get bubbles => [
        for (final m in _thread?.messages ?? const <ChatMessage>[])
          ChatBubbleFactory.make(
            body: m.body,
            time: AdminFormat.dateTime(m.createdAt),
            mine: m.author == ChatAuthor.courier,
            authorName: '${m.authorName} (${m.author == ChatAuthor.courier ? 'entregador' : 'cliente'})',
          ),
      ];
}
