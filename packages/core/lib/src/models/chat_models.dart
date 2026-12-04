import 'package:flutter/foundation.dart';

import 'models.dart';

/// Estado da conversa (029): antes de sair, aberta (na rua e na porta) ou encerrada.
enum ChatState {
  notOpen('not_open'),
  open('open'),
  closed('closed');

  const ChatState(this.apiValue);
  final String apiValue;

  static ChatState fromApi(String v) => values.firstWhere((s) => s.apiValue == v, orElse: () => closed);
}

/// Quem escreveu.
enum ChatAuthor {
  customer('customer'),
  courier('courier');

  const ChatAuthor(this.apiValue);
  final String apiValue;

  static ChatAuthor fromApi(String v) => v == 'courier' ? courier : customer;
}

@immutable
class ChatMessage {
  const ChatMessage({required this.id, required this.author, required this.authorName, required this.body, required this.createdAt});
  final String id;
  final ChatAuthor author;
  final String authorName;

  /// Texto puro: o app nunca transforma em link.
  final String body;
  final DateTime createdAt;

  factory ChatMessage.fromJson(Json json) => ChatMessage(
        id: json['id'] as String,
        author: ChatAuthor.fromApi(json['author'] as String),
        authorName: json['authorName'] as String? ?? '',
        body: json['body'] as String? ?? '',
        createdAt: DateTime.parse(json['createdAt'] as String),
      );
}

@immutable
class ChatThread {
  const ChatThread({required this.orderId, required this.state, required this.peerName, required this.messages, this.quickReplies = const []});
  final String orderId;
  final ChatState state;
  final String peerName;
  final List<ChatMessage> messages;

  /// Só para o entregador.
  final List<String> quickReplies;

  factory ChatThread.fromJson(Json json) => ChatThread(
        orderId: json['orderId'] as String,
        state: ChatState.fromApi(json['state'] as String),
        peerName: json['peerName'] as String? ?? '',
        messages: [for (final m in (json['messages'] as List? ?? const [])) ChatMessage.fromJson(m as Json)],
        quickReplies: [for (final q in (json['quickReplies'] as List? ?? const [])) q as String],
      );
}

/// Linha da lista de chats do ADM.
@immutable
class AdminChatRow {
  const AdminChatRow({
    required this.orderId,
    required this.number,
    required this.date,
    required this.messageCount,
    required this.state,
    this.courierName,
    this.customerUsername,
  });
  final String orderId;
  final String number;
  final DateTime date;
  final int messageCount;
  final ChatState state;
  final String? courierName;
  final String? customerUsername;

  factory AdminChatRow.fromJson(Json json) => AdminChatRow(
        orderId: json['orderId'] as String,
        number: json['number'] as String? ?? '',
        date: DateTime.parse(json['date'] as String),
        messageCount: (json['messageCount'] as num?)?.toInt() ?? 0,
        state: ChatState.fromApi(json['state'] as String),
        courierName: json['courierName'] as String?,
        customerUsername: json['customerUsername'] as String?,
      );
}
