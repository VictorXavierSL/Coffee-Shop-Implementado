import '../api/api_client.dart';
import '../models/chat_models.dart';
import '../models/models.dart';

/// Chat da entrega (029). [asCourier] escolhe as rotas do entregador da vez.
class ChatRepository {
  ChatRepository({required ApiClient api}) : _api = api;
  final ApiClient _api;

  String _base(String orderId, bool asCourier) => asCourier ? '/courier/deliveries/$orderId/chat' : '/orders/$orderId/chat';

  /// Conversa; com [after], só as mensagens mais novas.
  Future<ChatThread> thread(String orderId, {bool asCourier = false, String? after}) async =>
      ChatThread.fromJson((await _api.get(_base(orderId, asCourier), query: {if (after != null) 'after': after}))!);

  /// `409 chat_not_open`, `409 chat_closed` ou `429 chat_rate_limited`.
  Future<ChatMessage> send(String orderId, {required String body, required String clientMessageId, bool asCourier = false}) async =>
      ChatMessage.fromJson(
          (await _api.post('${_base(orderId, asCourier)}/messages', {'body': body, 'clientMessageId': clientMessageId}))!);

  /// ADM: lista com filtros e leitura (auditada).
  Future<({List<AdminChatRow> items, String? nextCursor})> adminList({String? courier, String? order, String? username, String? cursor}) async {
    final json = (await _api.get('/admin/chats', query: {
      if (courier != null && courier.trim().isNotEmpty) 'courier': courier.trim(),
      if (order != null && order.trim().isNotEmpty) 'order': order.trim(),
      if (username != null && username.trim().isNotEmpty) 'username': username.trim(),
      if (cursor != null) 'cursor': cursor,
    }))!;
    return (
      items: [for (final i in (json['items'] as List).cast<Json>()) AdminChatRow.fromJson(i)],
      nextCursor: json['nextCursor'] as String?,
    );
  }

  Future<ChatThread> adminThread(String orderId) async => ChatThread.fromJson((await _api.get('/admin/chats/$orderId'))!);
}
