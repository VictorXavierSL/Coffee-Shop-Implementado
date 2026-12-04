import 'package:core/core.dart';

abstract interface class OrderChatServer {
  Future<ChatThread> thread(String orderId, {String? after});
  Future<ChatMessage> send(String orderId, {required String body, required String clientMessageId});
}

class DefaultOrderChatServer implements OrderChatServer {
  DefaultOrderChatServer({required ChatRepository chat, required this.asCourier}) : _chat = chat;
  final ChatRepository _chat;
  final bool asCourier;

  @override
  Future<ChatThread> thread(String orderId, {String? after}) => _chat.thread(orderId, asCourier: asCourier, after: after);

  @override
  Future<ChatMessage> send(String orderId, {required String body, required String clientMessageId}) =>
      _chat.send(orderId, body: body, clientMessageId: clientMessageId, asCourier: asCourier);
}
