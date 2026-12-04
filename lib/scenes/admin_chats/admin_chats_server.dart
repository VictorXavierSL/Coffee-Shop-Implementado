import 'package:core/core.dart';

abstract interface class AdminChatsServer {
  Future<({List<AdminChatRow> items, String? nextCursor})> list({String? courier, String? order, String? username, String? cursor});
}

class DefaultAdminChatsServer implements AdminChatsServer {
  DefaultAdminChatsServer({required ChatRepository chat}) : _chat = chat;
  final ChatRepository _chat;

  @override
  Future<({List<AdminChatRow> items, String? nextCursor})> list({String? courier, String? order, String? username, String? cursor}) =>
      _chat.adminList(courier: courier, order: order, username: username, cursor: cursor);
}
