import 'package:core/core.dart';

abstract interface class AdminChatDetailServer {
  /// `GET /admin/chats/{orderId}`: só leitura, auditada.
  Future<ChatThread> thread(String orderId);
}

class DefaultAdminChatDetailServer implements AdminChatDetailServer {
  DefaultAdminChatDetailServer({required ChatRepository chat}) : _chat = chat;
  final ChatRepository _chat;

  @override
  Future<ChatThread> thread(String orderId) => _chat.adminThread(orderId);
}
