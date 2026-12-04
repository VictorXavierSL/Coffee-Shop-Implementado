import 'dart:async';

import 'package:core/core.dart';
import 'package:design_system/design_system.dart';
import 'package:flutter/foundation.dart';

import '../../app/admin_format.dart';
import '../../app/admin_scene.dart';
import '../../app/inter_screens/inter_screen_controller.dart';
import '../../app/inter_screens/inter_screen_priority.dart';
import '../../app/inter_screens/inter_screen_texts.dart';
import '../../app/pending_marks.dart';
import '../../app/safe_change_notifier.dart';
import 'order_chat_coordinator.dart';
import 'order_chat_server.dart';

/// Mensagem minha ainda não confirmada pelo servidor.
typedef LocalChatMessage = ({String clientId, String body, bool failed});

/// Chat da entrega (029 US1–US3), a mesma cena para o cliente e o entregador: consulta a cada 2 s
/// com a tela aberta (só as mensagens novas), "Enviando…", "Não enviada" com "Tentar de novo" (o
/// mesmo id não duplica), respostas rápidas do entregador e só leitura quando encerra.
class OrderChatViewModel extends ChangeNotifier with SafeChangeNotifier, InterScreenController, AdminErrorHandling {
  OrderChatViewModel({
    required this.orderId,
    required this.asCourier,
    required OrderChatServer server,
    required OrderChatCoordinator coordinator,
    required String Function() newId,
    this.pollEvery = const Duration(seconds: 2),
  })  : _server = server,
        _coordinator = coordinator,
        _newId = newId;

  final String orderId;
  final bool asCourier;
  final OrderChatServer _server;
  final OrderChatCoordinator _coordinator;
  final String Function() _newId;
  final Duration pollEvery;

  @override
  AdminSceneCoordinator get adminCoordinator => _coordinator;

  static const notOpenText = 'O chat abre quando o pedido sair para entrega.';
  static const closedText = 'Conversa encerrada';
  static const emptyText = 'Nenhuma mensagem ainda.';

  ChatState? _state;
  String _peer = '';
  List<ChatMessage> _messages = const [];
  List<LocalChatMessage> _local = const [];
  List<String> _quick = const [];
  Timer? _timer;
  bool _polling = false;

  ChatState? get state => _state;
  List<ChatMessage> get messages => _messages;
  List<LocalChatMessage> get local => _local;

  Future<void> load() async {
    final error = await runBlocking(InterScreenTexts.orderChat, () => _server.thread(orderId), (ChatThread t) {
      _state = t.state;
      _peer = t.peerName;
      _messages = t.messages;
      _quick = t.quickReplies;
      notifyListeners();
    });
    if (error != null) {
      _closeOnGone(error);
      return;
    }
    _timer?.cancel();
    _timer = Timer.periodic(pollEvery, (_) => poll());
  }

  /// Só as mensagens depois da última (R1). Sem rede, tenta na próxima volta.
  Future<void> poll() async {
    if (_polling) return;
    _polling = true;
    try {
      final t = await _server.thread(orderId, after: _messages.isEmpty ? null : _messages.last.id);
      _state = t.state;
      final known = {for (final m in _messages) m.id};
      _messages = [..._messages, ...t.messages.where((m) => !known.contains(m.id))];
      notifyListeners();
    } on ApiException catch (e) {
      _closeOnGone(e);
    } finally {
      _polling = false;
    }
  }

  /// Entregador redesignado ou entrega encerrada: a conversa some para ele.
  void _closeOnGone(ApiException e) {
    if (leaveOnAdminError(e)) return _timer?.cancel();
    if (e.statusCode == 404) {
      _timer?.cancel();
      _coordinator.showMessage(AppMessageFactory.info(closedText));
      _coordinator.close();
    }
  }

  Future<void> send(String text) => _deliver((clientId: _newId(), body: text, failed: false));

  Future<void> resend(String clientId) async {
    final m = _local.where((l) => l.clientId == clientId).firstOrNull;
    if (m != null) await _deliver((clientId: m.clientId, body: m.body, failed: false));
  }

  Future<void> _deliver(LocalChatMessage m) async {
    _local = [..._local.where((l) => l.clientId != m.clientId), m];
    notifyListeners();
    try {
      final saved = await _server.send(orderId, body: m.body, clientMessageId: m.clientId);
      _local = _local.where((l) => l.clientId != m.clientId).toList();
      if (!_messages.any((x) => x.id == saved.id)) _messages = [..._messages, saved];
    } on ApiException catch (e) {
      if (leaveOnAdminError(e)) return;
      if (PendingMarks.isOffline(e)) {
        _local = [for (final l in _local) l.clientId == m.clientId ? (clientId: l.clientId, body: l.body, failed: true) : l];
      } else {
        _local = _local.where((l) => l.clientId != m.clientId).toList();
        _coordinator.showMessage(AppMessageFactory.error(AdminErrorHandling.messageFor(e)));
        if (e.code == 'chat_closed') _state = ChatState.closed;
      }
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

  TopBarViewModel get topBar =>
      TopBarFactory.back(title: _peer.isEmpty ? 'Chat da entrega' : 'Chat com $_peer', onBack: _coordinator.close);

  bool _mine(ChatMessage m) => m.author == (asCourier ? ChatAuthor.courier : ChatAuthor.customer);

  List<ChatBubbleViewModel> get bubbles => [
        for (final m in _messages)
          ChatBubbleFactory.make(
            body: m.body,
            time: AdminFormat.hhmm(m.createdAt),
            mine: _mine(m),
            authorName: _mine(m) ? null : m.authorName,
          ),
        for (final l in _local)
          ChatBubbleFactory.make(
            body: l.body,
            time: '',
            mine: true,
            status: l.failed ? ChatBubbleStatus.failed : ChatBubbleStatus.sending,
            onRetry: l.failed ? () => resend(l.clientId) : null,
          ),
      ];

  ChatComposerViewModel get composer => ChatComposerFactory.make(
        onSend: send,
        disabledText: switch (_state) {
          ChatState.open => null,
          ChatState.notOpen => notOpenText,
          _ => closedText,
        },
      );

  QuickRepliesViewModel? get quickReplies =>
      asCourier && _state == ChatState.open && _quick.isNotEmpty ? QuickRepliesFactory.make(replies: _quick, onSelected: send) : null;
}
