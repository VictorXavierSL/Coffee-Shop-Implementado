import '../../app/admin_scene.dart';
import '../../app/app_navigator.dart';
import '../admin_chat_detail/admin_chat_detail_factory.dart';

abstract interface class AdminReviewDetailCoordinator implements AdminSceneCoordinator {
  /// 029: "Ver chat do pedido".
  Future<void> openChat(String orderId);
}

class DefaultAdminReviewDetailCoordinator with DefaultAdminSceneCoordinator implements AdminReviewDetailCoordinator {
  @override
  Future<void> openChat(String orderId) => AppNavigator.push<void>(AdminChatDetailFactory.make(orderId));
}
