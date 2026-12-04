import 'package:core/core.dart';

abstract interface class NotificationsServer {
  /// `GET /me/notifications?cursor=`.
  Future<NotificationPage> page({String? cursor});

  /// `POST /me/notifications/{id}/read`.
  Future<void> markRead(String id);

  /// `POST /me/notifications/read-all`.
  Future<void> markAllRead();
}

class DefaultNotificationsServer implements NotificationsServer {
  DefaultNotificationsServer({required NotificationRepository repository}) : _repository = repository;
  final NotificationRepository _repository;

  @override
  Future<NotificationPage> page({String? cursor}) => _repository.page(cursor: cursor);

  @override
  Future<void> markRead(String id) => _repository.markRead(id);

  @override
  Future<void> markAllRead() => _repository.markAllRead();
}
